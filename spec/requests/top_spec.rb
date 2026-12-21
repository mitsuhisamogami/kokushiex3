require 'rails_helper'

RSpec.describe 'Tops' do
  describe 'GET /' do
    it '未ログイン時にゲストログインのPOSTフォームと会員登録・ログインへの導線を表示する' do
      get root_path

      hero = Capybara.string(response.body).find('section', match: :first)
      expect(hero).to have_selector("form[action='#{users_guest_sign_in_path}'][method='post'] button",
                                    text: '登録不要で過去問を解く')
      expect(hero).to have_text("会員登録不要で#{User::GUEST_EXAM_LIMIT}回まで過去問演習ができます。")
      expect(hero).to have_link('無料会員登録', href: new_user_registration_path)
      expect(hero).to have_link('ログイン', href: new_user_session_path)
    end

    it 'ログイン済みの場合は試験選択へのリンクを表示する' do
      sign_in create(:user)
      get root_path

      hero = Capybara.string(response.body).find('section', match: :first)
      expect(hero).to have_link('過去問演習を始める', href: tests_select_path)
      expect(hero).to have_no_button('登録不要で過去問を解く')
    end

    it '収録年度がない場合は準備中と表示する' do
      create(:test, year: '2022')

      get root_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('国家試験の過去問を準備中です。', '過去問を準備中')
    end

    it '収録済みの年度と問題数を本文と特徴カードに表示し、年度追加を反映する' do
      create(:test, :available_for_practice, year: '2024')
      create(:test, :available_for_practice, year: '2025')
      create(:test, year: '2026')

      get root_path

      expect(response.body).to include('2024〜2025年（第59〜60回）', '2年分・4問に対応')
      expect(response.body).not_to include('過去10年分', '2026年')

      create(:test, :available_for_practice, year: '2023')
      get root_path

      expect(response.body).to include('2023〜2025年（第58〜60回）', '3年分・6問に対応')
    end

    it '収録されていない中間年度がある場合は収録年度を列挙する' do
      create(:test, :available_for_practice, year: '2023')
      create(:test, :available_for_practice, year: '2025')

      get root_path

      expect(response.body).to include('2023、2025年（第58、60回）', '2年分・4問に対応')
    end
  end
end
