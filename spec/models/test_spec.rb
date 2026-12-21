# == Schema Information
#
# Table name: tests
#
#  id         :bigint           not null, primary key
#  year       :string           not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
require 'rails_helper'

RSpec.describe Test do
  describe '.available_for_practice' do
    it '午前・午後の問題と選択肢、合格基準が揃った年度を取得する' do
      available = create(:test, :available_for_practice)
      empty = create(:test)
      create(:pass_mark, test: empty)
      missing_session = create(:test, :available_for_practice)
      missing_session.test_sessions.find_by!(session: 'PM').questions.destroy_all
      missing_choice = create(:test, :available_for_practice)
      missing_choice.test_sessions.first.questions.first.choices.destroy_all
      missing_pass_mark = create(:test, :available_for_practice)
      missing_pass_mark.pass_mark.destroy!

      expect(described_class.available_for_practice).to contain_exactly(available)
    end
  end
end
