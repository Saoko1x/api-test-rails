require 'rails_helper'

RSpec.describe 'Api::V1::Authentication', type: :request do
    let(:user) { create(:user, email: 'test@example.com', password: 'password123') }

    describe 'POST /api/v1/signup' do
      context 'with valid parameters' do
        let(:valid_params) do
          {
            user: {
              email: 'newuser@example.com',
              password: 'password123',
              password_confirmation: 'password123',
              name: 'New User',
              role: 'operario'
            }
          }
        end

        it 'creates a new user' do
          expect {
            post '/api/v1/signup', params: valid_params
          }.to change(User, :count).by(1)
        end

        it 'returns success message and token' do
          post '/api/v1/signup', params: valid_params

          expect(response).to have_http_status(:created)
          json_response = JSON.parse(response.body)
          expect(json_response['message']).to eq('Signed up successfully')
          expect(json_response['token']).to be_present
          expect(json_response['user']['email']).to eq('newuser@example.com')
          expect(json_response['user']['name']).to eq('New User')
          expect(json_response['user']['role']).to eq('operario')
        end
      end

      context 'with invalid parameters' do
        let(:invalid_params) do
          {
            user: {
              email: 'invalid',
              password: 'short',
              password_confirmation: 'different',
              name: ''
            }
          }
        end

        it 'does not create a user' do
          expect {
            post '/api/v1/signup', params: invalid_params
          }.not_to change(User, :count)
        end

        it 'returns error messages' do
          post '/api/v1/signup', params: invalid_params

          expect(response).to have_http_status(:unprocessable_entity)
          json_response = JSON.parse(response.body)
          expect(json_response['message']).to eq('Sign up failed')
          expect(json_response['errors']).to be_present
        end
      end

      context 'with duplicate email' do
        before { create(:user, email: 'existing@example.com') }

        it 'returns validation error' do
          post '/api/v1/signup', params: {
            user: {
              email: 'existing@example.com',
              password: 'password123',
              password_confirmation: 'password123',
              name: 'Test User'
            }
          }

          expect(response).to have_http_status(:unprocessable_entity)
          json_response = JSON.parse(response.body)
          expect(json_response['errors']).to include(a_string_matching(/Email/i))
        end
      end
    end

    describe 'POST /api/v1/login' do
      context 'with valid credentials' do
        it 'returns success message and token' do
          post '/api/v1/login', params: {
            user: {
              email: user.email,
              password: 'password123'
            }
          }

          expect(response).to have_http_status(:ok)
          json_response = JSON.parse(response.body)
          expect(json_response['message']).to eq('Logged in successfully')
          expect(json_response['token']).to be_present
          expect(json_response['user']['email']).to eq(user.email)
          expect(json_response['user']['id']).to eq(user.id)
        end
      end

      context 'with invalid email' do
        it 'returns unauthorized error' do
          post '/api/v1/login', params: {
            user: {
              email: 'wrong@example.com',
              password: 'password123'
            }
          }

          expect(response).to have_http_status(:unauthorized)
          json_response = JSON.parse(response.body)
          expect(json_response['error']).to eq('Invalid email or password')
        end
      end

      context 'with invalid password' do
        it 'returns unauthorized error' do
          post '/api/v1/login', params: {
            user: {
              email: user.email,
              password: 'wrongpassword'
            }
          }

          expect(response).to have_http_status(:unauthorized)
          json_response = JSON.parse(response.body)
          expect(json_response['error']).to eq('Invalid email or password')
        end
      end
    end

    describe 'DELETE /api/v1/logout' do
      it 'returns success message' do
        delete '/api/v1/logout'

        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)
        expect(json_response['message']).to eq('Logged out successfully')
      end
    end
  end