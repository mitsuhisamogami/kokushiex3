const eventNames = new Set([
  "guest_cta_click", "guest_login", "sign_up", "exam_start",
  "exam_complete", "mini_test_start", "mini_test_complete"
])
const userTypes = new Set(["anonymous", "guest", "member"])
const signupMethods = new Set(["email", "google_oauth2", "line", "developer"])
const publicPages = new Set([
  "/", "/tests/select", "/tests", "/mini_tests", "/examinations", "/scores",
  "/dashboard", "/account", "/registration", "/login", "/password", "/terms", "/other"
])

// Preserve common acquisition sources without sending arbitrary referrer paths or hosts.
const referralHosts = new Set([
  "google.com", "www.google.com", "google.co.jp", "www.google.co.jp",
  "bing.com", "www.bing.com", "search.yahoo.co.jp", "duckduckgo.com",
  "twitter.com", "x.com", "t.co", "facebook.com", "www.facebook.com",
  "l.facebook.com", "m.facebook.com", "instagram.com", "www.instagram.com",
  "l.instagram.com", "line.me", "www.youtube.com", "youtube.com"
])

const campaignSources = new Set([
  "google", "bing", "yahoo", "x", "twitter", "facebook", "instagram", "line", "youtube"
])
const campaignMedia = new Set(["organic", "social", "referral", "email", "cpc", "paid_social"])

let activeId
let previousLocation
let currentContext
let trackedBody

export function safeReferrer(value, origin) {
  try {
    const url = new URL(value)
    if (!["https:", "http:"].includes(url.protocol)) return ""
    if (url.origin === origin) return origin
    if (referralHosts.has(url.hostname)) return `https://${url.hostname}/`
    return "https://other.invalid/"
  } catch {
    return ""
  }
}

export function safeCampaign(search) {
  const query = new URLSearchParams(search)
  const source = query.get("utm_source")?.toLowerCase()
  const medium = query.get("utm_medium")?.toLowerCase()
  if (!campaignSources.has(source) || !campaignMedia.has(medium)) return {}

  return { campaign_source: source, campaign_medium: medium }
}

export function eventParameters(name, parameters, userType) {
  if (!eventNames.has(name)) return null

  const safe = { user_type: userTypes.has(userType) ? userType : "anonymous" }
  if (name === "sign_up" && signupMethods.has(parameters.method)) {
    safe.method = parameters.method
  }
  if (name === "exam_start" || name === "exam_complete") {
    const year = Number(parameters.exam_year)
    if (Number.isInteger(year) && year >= 1900 && year <= 2100) safe.exam_year = year
  }
  return safe
}

function measurementId() {
  return document.querySelector('meta[name="analytics-measurement-id"]')?.content
}

function debugMode() {
  return document.querySelector('meta[name="analytics-measurement-id"]')?.dataset?.debug === "true"
}

function preview() {
  return document.documentElement.hasAttribute("data-turbo-preview")
}

function pageContext() {
  const page = document.body.dataset.analyticsPage
  const path = publicPages.has(page) ? page : "/other"
  const location = window.location.origin + path
  return {
    page_location: location,
    page_title: path,
    page_referrer: previousLocation || safeReferrer(document.referrer, window.location.origin),
    ...(debugMode() ? { debug_mode: true } : {})
  }
}

function initialize() {
  const id = measurementId()
  if (!/^G-[A-Z0-9]+$/.test(id || "") || preview()) return false
  if (activeId) return activeId === id

  activeId = id
  window.dataLayer = window.dataLayer || []
  window.gtag = function () { window.dataLayer.push(arguments) }
  // Supply sanitized context before loading any Google script.
  const settings = {
    send_page_view: false,
    allow_google_signals: false,
    allow_ad_personalization_signals: false,
    ...safeCampaign(window.location.search),
    ...(debugMode() ? { debug_mode: true } : {})
  }
  window.gtag("set", { ...currentContext, ...settings })
  window.gtag("js", new Date())
  window.gtag("config", id, settings)
  const script = document.createElement("script")
  script.async = true
  script.src = `https://www.googletagmanager.com/gtag/js?id=${id}`
  script.referrerPolicy = "no-referrer"
  document.head.append(script)
  return true
}

function sendEvent(name, parameters = {}) {
  const safe = eventParameters(name, parameters, document.body.dataset.analyticsUserType)
  if (!safe || !currentContext || !initialize()) return

  window.gtag("event", name, { ...currentContext, ...safe })
}

function sendPendingEvents() {
  if (preview()) return
  document.querySelectorAll("[data-analytics-event]").forEach(marker => {
    const name = marker.dataset.analyticsEvent
    const parameters = JSON.parse(marker.dataset.analyticsParameters || "{}")
    // Consume the marker before dispatching so cache restoration cannot replay it.
    marker.remove()
    sendEvent(name, parameters)
  })
}

function trackPage() {
  if (preview() || !measurementId() || trackedBody === document.body) return
  currentContext = pageContext()
  if (!initialize()) return
  trackedBody = document.body
  window.gtag("set", currentContext)
  window.gtag("event", "page_view", {
    ...currentContext,
    user_type: userTypes.has(document.body.dataset.analyticsUserType)
      ? document.body.dataset.analyticsUserType : "anonymous"
  })
  previousLocation = currentContext.page_location
  sendPendingEvents()
}

if (typeof document !== "undefined") {
  document.addEventListener("turbo:load", trackPage)
  // Turbo can emit its initial load before the application module finishes loading.
  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", trackPage, { once: true })
  } else {
    trackPage()
  }
  document.addEventListener("click", event => {
    if (event.target.closest("[data-analytics-click='guest_cta_click']")) {
      sendEvent("guest_cta_click")
    }
  })
  document.addEventListener("turbo:before-stream-render", event => {
    const render = event.detail.render
    event.detail.render = async stream => {
      await render(stream)
      sendPendingEvents()
    }
  })
}
