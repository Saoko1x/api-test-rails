module Api
  module V1
    class RegistrationsController < ApplicationController
      skip_before_action :verify_authenticity_token, raise: false

      def create
        user = User.new(user_params)

        if user.save
          token = Warden::JWTAuth::UserEncoder.new.call(user, :user, nil).first

          render json: {
            message: 'Signed up successfully',
            user: {
              id: user.id,
              email: user.email,
              name: user.name,
              role: user.role
            },
            token: token
          }, status: :created
        else
          render json: {
            message: 'Sign up failed',
            errors: user.errors.full_messages
          }, status: :unprocessable_entity
        end
      end

      private

      def user_params
        params.require(:user).permit(:email, :password, :password_confirmation, :name, :role)
      end
    end
  end
end