xml.instruct!
xml.urlset(xmlns: 'http://www.sitemaps.org/schemas/sitemap/0.9') do
  paths = [root_path, tests_select_path] + @test_ids.map { |id| test_path(id) }
  paths.each do |path|
    xml.url do
      xml.loc public_seo_url(path)
    end
  end
end
