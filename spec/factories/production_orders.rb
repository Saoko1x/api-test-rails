FactoryBot.define do
    factory :production_order do
      type { 'NormalProductionOrder' }
      start_date { Date.today }
      expected_end_date { Date.today + 7.days }
      association :responsible, factory: :user, role: :responsable
      status { :pending }

      # Trait para órdenes normales
      trait :normal do
        type { 'NormalProductionOrder' }
      end

      # Trait para órdenes urgentes
      trait :urgent do
        type { 'UrgentProductionOrder' }
        deadline { Date.today + 5.days }
      end

      # Trait para órdenes terminadas
      trait :finished do
        status { :finished }
      end

      # Trait para órdenes canceladas
      trait :cancelled do
        status { :cancelled }
      end

      # Trait con tareas
      trait :with_tasks do
        after(:create) do |order|
          create_list(:task, 3, production_order: order)
        end
      end

      # Factory específica para órdenes normales
      factory :normal_production_order, class: 'NormalProductionOrder' do
        normal
      end

      # Factory específica para órdenes urgentes
      factory :urgent_production_order, class: 'UrgentProductionOrder' do
        urgent
      end
    end
  end