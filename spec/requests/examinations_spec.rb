require 'rails_helper'

RSpec.describe 'Examinations' do
  describe 'GET /examinations/:id' do
    let(:user) { create(:user) }
    let(:test) { create(:test) }
    let(:test_session) { create(:test_session, test:) }
    let(:examination) { create(:examination, test:, user:) }
    let!(:pass_mark) { create(:pass_mark, test:) }
    let!(:score) { create(:score, examination:) }
    let!(:question) { create(:question, test_session:) }
    let!(:choice) { create(:choice, question:) }
    let!(:user_response) { create(:user_response, examination:, choice:) }

    context '自分のexaminationにアクセスする場合' do
      before do
        sign_in user
      end

      it '正常にアクセスできる' do
        get examination_path(examination)
        expect(response).to have_http_status(:ok)
        expect(response.parsed_body.at_css('head meta[name="robots"]')['content']).to eq('noindex')
      end

      it '分野別正答率を表示する' do
        create(:question_tag, question:, tag: create(:tag, name: '運動療法'))

        get examination_path(examination)

        expect(response.body).to include('分野別正答率')
        expect(response.body).to include('tag-score-chart')
        expect(response.body).not_to include('chart1.png')
        expect(response.body).not_to include('chart3.png')
      end

      it 'レポートを初期表示し正誤表をタブで切り替える' do
        get examination_path(examination)

        expect(response.body).to include('data-controller="results-display"')
        expect(response.body).to include("data-panel='report'")
        expect(response.body).to include("data-panel='errata'")
        expect(response.body).to include('data-results-display-target="errata" class=\'hidden')
      end
    end

    context '他人のexaminationにアクセスしようとする場合' do
      let(:other_user) { create(:user) }
      let(:other_examination) { create(:examination, test:, user: other_user) }

      before do
        sign_in other_user
      end

      it 'アラートと共にリダイレクトされる' do
        get examination_path(examination)
        expect(response).to redirect_to(root_path)
        expect(flash[:alert]).to eq('指定されたデータが見つかりませんでした。')
      end
    end

    context '未ログインの場合' do
      it 'サインインページにリダイレクトされる' do
        get examination_path(examination)
        expect(response).to redirect_to(new_user_session_path)
      end
    end
  end
end
