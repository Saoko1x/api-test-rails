FactoryBot.define do
    factory :task do
      description { Faker::Lorem.sentence }
      expected_end_date { Date.today + 3.days }
      status { :pending }
      association :production_order, factory: :normal_production_order

      trait :pending do
        status { :pending }
      end

      trait :finished do
        status { :finished }
      end

      trait :expired do
        status { :pending }
        expected_end_date { Date.today - 3.days }
      end
    end
  end