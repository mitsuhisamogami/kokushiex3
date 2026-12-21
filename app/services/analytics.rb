module Analytics
  def self.measurement_id
    return if Rails.env.test?

    id = ENV.fetch('GA_MEASUREMENT_ID', nil)
    id if id&.match?(/\AG-[A-Z0-9]+\z/)
  end
end
