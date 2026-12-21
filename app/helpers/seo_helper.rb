module SeoHelper
  PUBLIC_ORIGIN = 'https://app.kokushiex.com'.freeze

  def public_seo_url(path)
    "#{PUBLIC_ORIGIN}#{path}"
  end

  def public_seo_tags(title:, description:, path:)
    tags = [
      tag.title("#{title}｜国試ex"),
      tag.meta(name: 'description', content: description),
      tag.link(rel: 'canonical', href: public_seo_url(path))
    ]
    safe_join(tags, "\n")
  end
end
