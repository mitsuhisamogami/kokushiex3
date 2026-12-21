require 'rails_helper'

RSpec.describe 'Tests' do
  describe 'GET /tests/:id' do
    it '演習可能な年度は回答フォームを表示する' do
      test = create(:test, :available_for_practice)

      get test_path(test)

      expect(response).to have_http_status(:success)
      expect(response.body).to include('テストを終了する', 'user_response[choice_ids][]')
    end

    it '問題未登録年度は年度選択へ案内する' do
      test = create(:test)
      create(:test_session, test:, session: 'AM')
      create(:test_session, test:, session: 'PM')

      get test_path(test)

      expect(response).to redirect_to(tests_select_path)
      follow_redirect!
      expect(response.body).to include('この年度の過去問は未収録です。')
      expect(response.body).not_to include('テストを終了する')
    end

    it '選択肢未登録の問題がある年度も年度選択へ案内する' do
      test = create(:test, :available_for_practice)
      create(:question, test_session: test.test_sessions.first)

      get test_path(test)

      expect(response).to redirect_to(tests_select_path)
    end
  end
end
