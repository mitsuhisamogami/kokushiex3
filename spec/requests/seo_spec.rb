require 'rails_helper'

RSpec.describe 'SEO' do
  let(:origin) { 'https://app.kokushiex.com' }

  def document
    response.parsed_body
  end

  describe '公開ページ' do
    it 'トップページに検索用のタイトル、説明、正規URLを設定する' do
      host! 'preview.example.com'
      get root_path, params: { utm_source: 'social' }

      expect(response).to have_http_status(:ok)
      expect(document.at_css('head title').text).to eq('理学療法士国家試験の過去問・無料演習｜国試ex')
      expect(document.at_css('head meta[name="description"]')['content']).to include('会員登録不要')
      expect(document.at_css('head link[rel="canonical"]')['href']).to eq("#{origin}/")
      expect(document.at_css('head meta[name="robots"]')).to be_nil
    end

    it '年度選択ページに固有のSEOタグを設定する' do
      get tests_select_path

      expect(response).to have_http_status(:ok)
      expect(document.at_css('head title').text).to eq('理学療法士国家試験の過去問一覧｜国試ex')
      expect(document.at_css('head meta[name="description"]')['content']).to include('年度別')
      expect(document.at_css('head link[rel="canonical"]')['href']).to eq("#{origin}#{tests_select_path}")
      expect(document.at_css('head meta[name="robots"]')).to be_nil
    end

    it '年度別の試験回、年度、問題数をSEOタグに反映する' do
      test = create(:test, :available_for_practice, year: '2026')

      get test_path(test), params: { utm_source: 'social' }

      expect(response).to have_http_status(:ok)
      expect(document.at_css('head title').text).to eq('第61回 理学療法士国家試験の過去問（2026年度）｜国試ex')
      expect(document.at_css('head meta[name="description"]')['content']).to include('第61回（2026年度）', '過去問2問')
      expect(document.at_css('head link[rel="canonical"]')['href']).to eq("#{origin}#{test_path(test)}")
      expect(document.at_css('head meta[name="robots"]')).to be_nil
    end
  end

  describe '検索対象外のページ' do
    it 'ログイン、会員登録、利用規約、プライバシーポリシーにnoindexを設定する' do
      [new_user_session_path, new_user_registration_path, terms_of_use_path, privacy_policy_path].each do |path|
        get path

        expect(response).to have_http_status(:ok)
        expect(document.at_css('head meta[name="robots"]')['content']).to eq('noindex')
        expect(document.at_css('head link[rel="canonical"]')).to be_nil
      end
    end

    it 'ログイン後のダッシュボードとマイページにnoindexを設定する' do
      sign_in create(:user)
      [dashboard_path, account_path].each do |path|
        get path

        expect(response).to have_http_status(:ok)
        expect(document.at_css('head meta[name="robots"]')['content']).to eq('noindex')
      end
    end
  end

  describe 'GET /sitemap.xml' do
    def sitemap_locations
      Nokogiri::XML(response.body).xpath('//sm:loc', 'sm' => 'http://www.sitemaps.org/schemas/sitemap/0.9').map(&:text)
    end

    it '演習可能な年度の正規URLのみを含み、新たな年度の収録に追従する' do
      available = create(:test, :available_for_practice)
      create(:test)
      incomplete = create(:test, :available_for_practice)
      incomplete.test_sessions.first.questions.first.choices.destroy_all
      host! 'preview.example.com'

      get '/sitemap.xml'

      expect(response).to have_http_status(:ok)
      expect(response.media_type).to eq('application/xml')
      expect(Nokogiri::XML(response.body).errors).to be_empty
      expected_urls = ["#{origin}/", "#{origin}#{tests_select_path}", "#{origin}#{test_path(available)}"]
      expect(sitemap_locations).to match_array(expected_urls)

      added = create(:test, :available_for_practice)
      get '/sitemap.xml'

      expect(sitemap_locations).to match_array(expected_urls + ["#{origin}#{test_path(added)}"])
    end

    it '収録済み年度がない場合も公開ページのサイトマップを配信する' do
      get '/sitemap.xml'

      expect(response).to have_http_status(:ok)
      expect(sitemap_locations).to contain_exactly("#{origin}/", "#{origin}#{tests_select_path}")
    end

    it '掲載する全URLが未ログインで表示でき、正規URLも一致する' do
      create(:test, :available_for_practice)
      get '/sitemap.xml'

      sitemap_locations.each do |url|
        get URI.parse(url).path

        expect(response).to have_http_status(:ok)
        expect(document.at_css('head link[rel="canonical"]')['href']).to eq(url)
        expect(document.at_css('head meta[name="robots"]')).to be_nil
      end
    end
  end

  describe 'GET /robots.txt' do
    it '公開サイトマップをクロール可能な状態で案内する' do
      get '/robots.txt'

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('User-agent: *', 'Allow: /', "Sitemap: #{origin}/sitemap.xml")
    end
  end
end
