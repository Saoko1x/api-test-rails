module Api
  module V1
    # Compatibility bug between Devise-JWT and Rails 8 namespaces 
    class SessionsController < ApplicationController
      skip_before_action :verify_authenticity_token, raise: false

      def create
        user = User.find_by(email: params[:user][:email])

        if user&.valid_password?(params[:user][:password])
          token = Warden::JWTAuth::UserEncoder.new.call(user, :user, nil).first

          render json: {
            message: 'Logged in successfully',
            user: {
              id: user.id,
              email: user.email,
              name: user.name,
              role: user.role
            },
            token: token
          }, status: :ok
        else
          render json: { error: 'Invalid email or password' }, status: :unauthorized
        end
      end

      def destroy
        render json: { message: 'Logged out successfully' }, status: :ok
      end
    end
  end
end