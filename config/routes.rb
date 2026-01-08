Rails.application.routes.draw do
  # Health check
  get "up" => "rails/health#show", as: :rails_health_check

  # API routes
  namespace :api do
    namespace :v1 do
      # Custom Devise routes
      devise_scope :user do
        post 'login', to: 'sessions#create'
        delete 'logout', to: 'sessions#destroy'
        post 'signup', to: 'registrations#create'
      end

      # Production Orders CRUD
      resources :production_orders do
        collection do
          get :statistics
          get :urgent_with_details
          get :urgent_with_expired_tasks
        end
      end
    end
  end
end
