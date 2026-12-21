class TopController < ApplicationController
  def index
    @tests = Test.available_for_practice.order(:year).decorate
    @question_count = Question.joins(:test_session).where(test_sessions: { test_id: @tests.map(&:id) }).count
  end
end
