# == Schema Information
#
# Table name: tests
#
#  id         :bigint           not null, primary key
#  year       :string           not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
class Test < ApplicationRecord
  has_many :test_sessions, dependent: :destroy
  has_one :pass_mark, dependent: :destroy
  has_many :examinations, through: :test_sessions, dependent: :destroy

  validates :year, presence: true

  # 午前・午後の問題、全問題の選択肢、合格基準が揃っている年度のみ演習可能とする。
  scope :available_for_practice, lambda {
    populated_tests = TestSession.joins(:questions)
                                 .where(session: %w[AM PM])
                                 .group(:test_id)
                                 .having('COUNT(DISTINCT test_sessions.session) = 2')
                                 .select(:test_id)
    incomplete_tests = TestSession.joins(:questions)
                                  .where(questions: { id: Question.where.missing(:choices).select(:id) })
                                  .select(:test_id)

    joins(:pass_mark).where(id: populated_tests).where.not(id: incomplete_tests).distinct
  }
end
