import assert from "node:assert/strict"
import { test } from "node:test"
import { safeReferrer, safeCampaign, eventParameters } from "../../app/javascript/analytics.js"

test("referrer excludes query, fragment, arbitrary hosts and credentials", () => {
  const origin = "https://kokushiex.example"
  assert.equal(safeReferrer("https://www.google.com/search?q=private@example.com", origin), "https://www.google.com/")
  assert.equal(safeReferrer("https://kokushiex.example/examinations/123?token=secret", origin), origin)
  assert.equal(safeReferrer("https://private-user.example.com/secret", origin), "https://other.invalid/")
  assert.equal(safeReferrer("javascript:alert(1)", origin), "")
  assert.equal(safeReferrer("", origin), "")
})

test("campaign attribution only accepts predefined source and medium", () => {
  assert.deepEqual(safeCampaign("?utm_source=line&utm_medium=social&utm_campaign=private@example.com"),
    { campaign_source: "line", campaign_medium: "social" })
  assert.deepEqual(safeCampaign("?utm_source=private@example.com&utm_medium=social"), {})
  assert.deepEqual(safeCampaign("?utm_source=google&utm_medium=private"), {})
})

test("event parameters allow only known types and bounded years", () => {
  assert.deepEqual(eventParameters("exam_complete", {
    exam_year: 2024, user_id: 123, email: "person@example.com", answer: "A"
  }, "guest"), { user_type: "guest", exam_year: 2024 })
  assert.deepEqual(eventParameters("sign_up", { method: "google_oauth2", name: "test" }, "member"),
    { user_type: "member", method: "google_oauth2" })
  assert.deepEqual(eventParameters("sign_up", { method: "private@example.com" }, "private"),
    { user_type: "anonymous" })
  assert.equal(eventParameters("unknown", {}, "member"), null)
})

test("page loads, Turbo previews, stream completion and cached markers are handled once", async () => {
  const listeners = new Map()
  const markers = []
  const scripts = []
  let isPreview = false
  const marker = (name, parameters = {}) => {
    const item = {
      dataset: { analyticsEvent: name, analyticsParameters: JSON.stringify(parameters) },
      remove() { markers.splice(markers.indexOf(item), 1) }
    }
    markers.push(item)
    return item
  }
  globalThis.window = {
    location: { origin: "https://kokushiex.example", href: "https://kokushiex.example/?email=private@example.com" }
  }
  globalThis.document = {
    readyState: "interactive",
    referrer: "https://www.google.com/search?q=sensitive",
    body: { dataset: { analyticsPage: "/", analyticsUserType: "anonymous" } },
    documentElement: { hasAttribute: () => isPreview },
    querySelector: () => ({ content: "G-TEST123", dataset: { debug: "true" } }),
    querySelectorAll: () => [...markers],
    addEventListener: (name, listener) => listeners.set(name, listener),
    createElement: () => ({}),
    head: { append: script => scripts.push(script) }
  }
  await import("../../app/javascript/analytics.js?lifecycle")
  const events = () => window.dataLayer.filter(args => args[0] === "event").map(args => args[1])
  const load = () => listeners.get("turbo:load")()
  load()
  assert.deepEqual(events(), ["page_view"])
  const initialSettings = window.dataLayer.find(args => args[0] === "set")[1]
  assert.equal(initialSettings.send_page_view, false)
  assert.equal(initialSettings.allow_google_signals, false)
  assert.equal(initialSettings.allow_ad_personalization_signals, false)
  const pageView = window.dataLayer.find(args => args[0] === "event")[2]
  assert.equal(pageView.debug_mode, true)

  document.body = { dataset: { analyticsPage: "/tests", analyticsUserType: "guest" } }
  const start = marker("exam_start", { exam_year: 2024 })
  isPreview = true
  load()
  assert.deepEqual(events(), ["page_view"])
  isPreview = false
  load()
  load()
  assert.deepEqual(events(), ["page_view", "page_view", "exam_start"])
  assert.ok(!markers.includes(start))

  document.body = { dataset: { analyticsPage: "/mini_tests", analyticsUserType: "guest" } }
  marker("mini_test_start")
  load()
  const stream = { detail: { render: async () => marker("mini_test_complete") } }
  listeners.get("turbo:before-stream-render")(stream)
  await stream.detail.render({})
  const unrelatedStream = { detail: { render: async () => {} } }
  listeners.get("turbo:before-stream-render")(unrelatedStream)
  await unrelatedStream.detail.render({})
  assert.deepEqual(events(), [
    "page_view", "page_view", "exam_start", "page_view", "mini_test_start", "mini_test_complete"
  ])
  assert.equal(scripts.length, 1)
  assert.ok(!JSON.stringify(window.dataLayer).includes("private@example.com"))
  assert.ok(!JSON.stringify(window.dataLayer).includes("sensitive"))

  delete globalThis.document
  delete globalThis.window
})
