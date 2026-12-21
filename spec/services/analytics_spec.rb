require 'rails_helper'

RSpec.describe Analytics do
  describe '.measurement_id' do
    before { allow(ENV).to receive(:fetch).and_call_original }

    it 'テスト環境では有効なIDがあっても無効にする' do
      allow(ENV).to receive(:fetch).with('GA_MEASUREMENT_ID', nil).and_return('G-TEST123')
      expect(described_class.measurement_id).to be_nil
    end

    context '検証・本番環境の場合' do
      before { allow(Rails.env).to receive(:test?).and_return(false) }

      it '正しい測定IDを読み込む' do
        allow(ENV).to receive(:fetch).with('GA_MEASUREMENT_ID', nil).and_return('G-TEST123')
        expect(described_class.measurement_id).to eq('G-TEST123')
      end

      it '未設定・不正なIDでは計測しない' do
        allow(ENV).to receive(:fetch).with('GA_MEASUREMENT_ID', nil).and_return(nil, '', 'G-invalid?')
        3.times { expect(described_class.measurement_id).to be_nil }
      end
    end
  end
end
