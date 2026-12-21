require 'rails_helper'

RSpec.describe 'Analytics events' do
  def event_marker(name)
    response.parsed_body.at_css("[data-analytics-event='#{name}']")
  end

  it '未ログインの初回アクセスでもCSPのnonceが有効である' do
    get root_path
    nonce = response.parsed_body.at_css('meta[name="csp-nonce"]')['content']
    expect(nonce).to be_present
    expect(response.headers['Content-Security-Policy']).to include("'nonce-#{nonce}'")
    expect(response.parsed_body.at_css('script[type="importmap"]')['nonce']).to eq(nonce)

    get root_path
    expect(response.parsed_body.at_css('meta[name="csp-nonce"]')['content']).not_to eq(nonce)
  end

  it 'テスト環境では測定IDが設定されていても計測しない' do
    allow(ENV).to receive(:fetch).and_call_original
    allow(ENV).to receive(:fetch).with('GA_MEASUREMENT_ID', nil).and_return('G-TEST123')
    get root_path
    expect(response.body).not_to include('analytics-measurement-id')
  end

  context '計測が有効な場合' do
    before { allow(Analytics).to receive(:measurement_id).and_return('G-TEST123') }

    it '計測IDと公開画面種別を出力し、ゲスト利用を成功時のみ一度通知する' do
      get root_path
      expect(response.parsed_body.at_css("meta[name='analytics-measurement-id']")['content']).to eq('G-TEST123')
      expect(response.parsed_body.at_css('body')['data-analytics-user-type']).to eq('anonymous')
      expect(response.parsed_body.at_css("[data-analytics-click='guest_cta_click']")).to be_present

      post users_guest_sign_in_path
      follow_redirect!
      expect(event_marker('guest_login')).to be_present
      expect(response.parsed_body.at_css('body')['data-analytics-user-type']).to eq('guest')
      get tests_select_path
      expect(event_marker('guest_login')).to be_nil
    end

    it 'メール登録成功のみを通知し、個人情報を含めない' do
      post user_registration_path, params: {
        user: { username: '測定対象', email: 'analytics@example.com', password: 'password',
                password_confirmation: 'password' }
      }
      follow_redirect!
      marker = event_marker('sign_up')
      expect(JSON.parse(marker['data-analytics-parameters'])).to eq('method' => 'email')
      expect(response.parsed_body.at_css('body')['data-analytics-user-type']).to eq('member')
      get dashboard_path
      expect(event_marker('sign_up')).to be_nil
    end

    it '登録エラーでは成功イベントを作らない' do
      post user_registration_path, params: { user: { email: 'invalid', password: 'bad' } }
      expect(event_marker('sign_up')).to be_nil
    end

    it '模試開始と結果の保存成功のみを通知する' do
      test = create(:test, :available_for_practice)
      sign_in create(:user)
      get test_path(test), params: { email: 'private@example.com' }
      expect(JSON.parse(event_marker('exam_start')['data-analytics-parameters'])).to eq('exam_year' => test.year)
      expect(response.parsed_body.at_css('body')['data-analytics-page']).to eq('/tests')

      post user_responses_path, params: { user_response: { test_id: test.id } }
      follow_redirect!
      expect(event_marker('exam_complete')).to be_present
      get examination_path(Examination.last)
      expect(event_marker('exam_complete')).to be_nil
    end

    it '未収録年度の提出では完了イベントを発火しない' do
      sign_in create(:user)
      post user_responses_path, params: { user_response: { test_id: create(:test).id } }
      follow_redirect!
      expect(event_marker('exam_complete')).to be_nil
    end

    it '小テストの有効な出題と採点成功だけを通知する' do
      question = create(:question)
      tag = create(:tag)
      create(:question_tag, question:, tag:)
      get mini_tests_path, params: { search: { tag_ids: [tag.id], question_count: 10 } }
      expect(event_marker('mini_test_start')).to be_present

      headers = { 'Accept' => 'text/vnd.turbo-stream.html' }
      post(mini_tests_path, params: { question_ids: [question.id] }, headers:)
      expect(response.body).to include('data-analytics-event="mini_test_complete"')

      post(mini_tests_path, params: { question_ids: [] }, headers:)
      expect(response.body).not_to include('data-analytics-event="mini_test_complete"')
    end
  end
end
