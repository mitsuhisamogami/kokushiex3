require 'rails_helper'

RSpec.describe 'Tests::Selections' do
  describe 'GET /tests/select' do
    it '演習可能な年度のみ降順で表示する' do
      oldest_test = create(:test, :available_for_practice, year: '2024')
      latest_test = create(:test, :available_for_practice, year: '2026')
      middle_test = create(:test, :available_for_practice, year: '2025')
      create(:test, year: '2022')
      incomplete = create(:test, :available_for_practice, year: '2023')
      incomplete.test_sessions.first.questions.first.choices.destroy_all

      get tests_select_path

      expect(response).to have_http_status(:success)
      expect(response.parsed_body.css('#year-panel h1').map(&:text)).to eq(['年度から選択'])
      expect(response.body).to match(/第61回（2026年度）.*第60回（2025年度）.*第59回（2024年度）/m)
      expect(response.body).not_to include('2022年度', '2023年度')
      links = response.parsed_body.css('#year-panel a[href]').pluck('href')
      expect(links).to eq([test_path(latest_test), test_path(middle_test), test_path(oldest_test)])
    end

    it '演習可能な年度がない場合は準備中と表示する' do
      create(:test, year: '2022')

      get tests_select_path

      expect(response.body).to include('演習できる年度は現在準備中です。')
      expect(response.body).not_to include('2022年度')
    end
  end
end
