class SitemapsController < ApplicationController
  def show
    @test_ids = Test.available_for_practice.order(:id).pluck(:id)
  end
end
