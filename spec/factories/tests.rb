# == Schema Information
#
# Table name: tests
#
#  id         :bigint           not null, primary key
#  year       :string           not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
FactoryBot.define do
  factory :test do
    year { rand(2014..2024) }
    created_at { Time.zone.now }
    updated_at { Time.zone.now }

    trait :available_for_practice do
      after(:create) do |test|
        create(:pass_mark, test:)
        %w[AM PM].each do |session|
          test_session = create(:test_session, test:, session:)
          question = create(:question, test_session:)
          create(:choice, question:, is_correct: true)
        end
      end
    end
  end
end
