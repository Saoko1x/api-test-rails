module Api
  module V1
    class BaseController < ActionController::API
      include Pundit::Authorization

      before_action :authenticate_user!

      rescue_from ActiveRecord::RecordNotFound, with: :not_found
      rescue_from ActiveRecord::RecordInvalid, with: :unprocessable_entity
      rescue_from Pundit::NotAuthorizedError, with: :forbidden

      private

  def authenticate_user!
    token = request.headers['Authorization']&.split(' ')&.last

        if token
        begin
            # Decodificar el token manualmente
            secret = Rails.application.credentials.secret_key_base
            decoded = JWT.decode(token, secret, true, { algorithm: 'HS256' })

            # El payload está en decoded[0], extraer el user_id
            user_id = decoded[0]['sub']
            @current_user = User.find(user_id)
        rescue JWT::DecodeError, ActiveRecord::RecordNotFound
            render json: { error: 'Invalid token' }, status: :unauthorized
        end
        else
        render json: { error: 'Missing token' }, status: :unauthorized
        end
    end

      def current_user
        @current_user
      end

      def not_found(exception)
        render json: { error: exception.message }, status: :not_found
      end

      def unprocessable_entity(exception)
        render json: { error: exception.message }, status: :unprocessable_entity
      end

      def forbidden
        render json: { error: 'You are not authorized to perform this action' }, status: :forbidden
      end
    end
  end
end