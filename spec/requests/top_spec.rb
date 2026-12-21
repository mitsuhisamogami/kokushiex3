require 'rails_helper'

RSpec.describe 'Tops' do
  describe 'GET /' do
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
