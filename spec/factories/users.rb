FactoryBot.define do
    factory :user do
      sequence(:email) { |n| "user#{n}@test.com" }
      password { 'password123' }
      name { Faker::Name.name }
      role { :operario }

      trait :admin do
        role { :admin }
      end

      trait :responsable do
        role { :responsable }
      end

      trait :operario do
        role { :operario }
      end
    end
  end