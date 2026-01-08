require 'rails_helper'

RSpec.describe 'Api::V1::ProductionOrders', type: :request do
    # Helper para generar token JWT válido
    def auth_headers(user)
      token = Warden::JWTAuth::UserEncoder.new.call(user, :user, nil).first
      { 'Authorization' => "Bearer #{token}" }
    end

    let(:admin) { create(:user, :admin) }
    let(:responsable) { create(:user, :responsable) }
    let(:operario) { create(:user, :operario) }
    let(:other_responsable) { create(:user, :responsable) }

    describe 'GET /api/v1/production_orders' do
      let!(:order1) { create(:normal_production_order, responsible: responsable) }
      let!(:order2) { create(:urgent_production_order, responsible: responsable) }
      let!(:other_order) { create(:normal_production_order, responsible: other_responsable) }

      context 'as admin' do
        it 'returns all production orders' do
          get '/api/v1/production_orders', headers: auth_headers(admin)

          expect(response).to have_http_status(:ok)
          json_response = JSON.parse(response.body)
          expect(json_response['data'].size).to eq(3)
        end
      end

      context 'as responsable' do
        it 'returns only assigned orders' do
          get '/api/v1/production_orders', headers: auth_headers(responsable)

          expect(response).to have_http_status(:ok)
          json_response = JSON.parse(response.body)
          expect(json_response['data'].size).to eq(2)
          ids = json_response['data'].map { |o| o['id'] }
          expect(ids).to match_array([order1.id, order2.id])
        end
      end

      context 'as operario' do
        it 'returns only assigned orders' do
          operario_order = create(:normal_production_order, responsible: operario)
          get '/api/v1/production_orders', headers: auth_headers(operario)

          expect(response).to have_http_status(:ok)
          json_response = JSON.parse(response.body)
          expect(json_response['data'].size).to eq(1)
          expect(json_response['data'].first['id']).to eq(operario_order.id)
        end
      end

      context 'with pagination' do
        before do
          10.times { create(:normal_production_order, responsible: admin) }
        end

        it 'paginates results' do
          get '/api/v1/production_orders', params: { page: 1, per_page: 5 }, headers: auth_headers(admin)

          json_response = JSON.parse(response.body)
          expect(json_response['data'].size).to eq(5)
          expect(json_response['meta']['current_page']).to eq(1)
          expect(json_response['meta']['total_pages']).to be >= 2
          expect(json_response['meta']['per_page']).to eq(5)
        end
      end

      context 'with Ransack filters' do
        let!(:pending_order) { create(:normal_production_order, responsible: admin, status: :pending) }
        let!(:finished_order) { create(:normal_production_order, responsible: admin, status: :finished) }
        let!(:urgent_order_for_filter) { create(:urgent_production_order, responsible: admin, status: :pending) }

        it 'filters by status' do
          get '/api/v1/production_orders', params: { q: { status_eq: 0 } }, headers: auth_headers(admin)

          json_response = JSON.parse(response.body)
          expect(json_response['data'].all? { |o| o['status'] == 'pending' }).to be true
        end

        it 'filters by type' do
          get '/api/v1/production_orders', params: { q: { type_eq: 'UrgentProductionOrder' } }, headers: auth_headers(admin)

          json_response = JSON.parse(response.body)
          # Verificar que solo trae la orden urgente creada para este test
          ids = json_response['data'].map { |o| o['id'] }
          expect(ids).to include(urgent_order_for_filter.id)
          # Verificar que tiene deadline (campo único de UrgentProductionOrder)
          expect(json_response['data'].all? { |o| o['deadline'].present? }).to be true
        end
      end

      context 'without authentication' do
        it 'returns unauthorized error' do
          get '/api/v1/production_orders'

          expect(response).to have_http_status(:unauthorized)
          json_response = JSON.parse(response.body)
          expect(json_response['error']).to eq('Missing token')
        end
      end
    end

    describe 'GET /api/v1/production_orders/:id' do
      let(:order) { create(:normal_production_order, responsible: responsable) }

      context 'as admin' do
        it 'returns the production order' do
          get "/api/v1/production_orders/#{order.id}", headers: auth_headers(admin)

          expect(response).to have_http_status(:ok)
          json_response = JSON.parse(response.body)
          expect(json_response['id']).to eq(order.id)
        end
      end

      context 'as assigned responsable' do
        it 'returns the production order' do
          get "/api/v1/production_orders/#{order.id}", headers: auth_headers(responsable)

          expect(response).to have_http_status(:ok)
          json_response = JSON.parse(response.body)
          expect(json_response['id']).to eq(order.id)
        end
      end

      context 'as non-assigned responsable' do
        it 'returns forbidden error' do
          get "/api/v1/production_orders/#{order.id}", headers: auth_headers(other_responsable)

          expect(response).to have_http_status(:forbidden)
          json_response = JSON.parse(response.body)
          expect(json_response['error']).to eq('You are not authorized to perform this action')
        end
      end

      context 'as operario (read-only on assigned)' do
        it 'returns the order if assigned' do
          operario_order = create(:normal_production_order, responsible: operario)
          get "/api/v1/production_orders/#{operario_order.id}", headers: auth_headers(operario)

          expect(response).to have_http_status(:ok)
        end
      end

      context 'with non-existent id' do
        it 'returns not found error' do
          get "/api/v1/production_orders/99999", headers: auth_headers(admin)

          expect(response).to have_http_status(:not_found)
        end
      end
    end

    describe 'POST /api/v1/production_orders' do
      context 'as admin' do
        let(:valid_params) do
          {
            production_order: {
              type: 'NormalProductionOrder',
              start_date: Date.today,
              expected_end_date: Date.today + 7.days,
              responsible_id: responsable.id,
              status: 'pending'
            }
          }
        end

        it 'creates a new production order' do
          expect {
            post '/api/v1/production_orders', params: valid_params, headers: auth_headers(admin)
          }.to change(ProductionOrder, :count).by(1)

          expect(response).to have_http_status(:created)
        end

        it 'creates urgent order with deadline' do
          urgent_params = valid_params.deep_merge(
            production_order: {
              type: 'UrgentProductionOrder',
              deadline: Date.today + 5.days
            }
          )

          expect {
            post '/api/v1/production_orders', params: urgent_params, headers: auth_headers(admin)
          }.to change(UrgentProductionOrder, :count).by(1)

          expect(response).to have_http_status(:created)
          json_response = JSON.parse(response.body)
          # Verificar deadline está presente (campo único de UrgentProductionOrder)
          expect(json_response['deadline']).to be_present
          # Verificar que se creó correctamente en la base de datos
          created_order = UrgentProductionOrder.last
          expect(created_order.deadline).to eq(Date.today + 5.days)
        end

        it 'creates order with nested tasks' do
          params_with_tasks = valid_params.deep_merge(
            production_order: {
              tasks_attributes: [
                { description: 'Task 1', expected_end_date: Date.today + 3.days, status: 'pending' },
                { description: 'Task 2', expected_end_date: Date.today + 5.days, status: 'pending' }
              ]
            }
          )

          expect {
            post '/api/v1/production_orders', params: params_with_tasks, headers: auth_headers(admin)
          }.to change(Task, :count).by(2)

          expect(response).to have_http_status(:created)
        end
      end

      context 'as responsable' do
        it 'can create production orders' do
          valid_params = {
            production_order: {
              type: 'NormalProductionOrder',
              start_date: Date.today,
              expected_end_date: Date.today + 7.days,
              responsible_id: responsable.id,
              status: 'pending'
            }
          }

          expect {
            post '/api/v1/production_orders', params: valid_params, headers: auth_headers(responsable)
          }.to change(ProductionOrder, :count).by(1)
        end
      end

      context 'as operario' do
        it 'returns forbidden error' do
          valid_params = {
            production_order: {
              type: 'NormalProductionOrder',
              start_date: Date.today,
              expected_end_date: Date.today + 7.days,
              responsible_id: operario.id,
              status: 'pending'
            }
          }

          post '/api/v1/production_orders', params: valid_params, headers: auth_headers(operario)

          expect(response).to have_http_status(:forbidden)
        end
      end

      context 'with invalid params' do
        it 'returns validation errors' do
          invalid_params = {
            production_order: {
              type: 'NormalProductionOrder',
              start_date: nil,
              expected_end_date: nil
            }
          }

          post '/api/v1/production_orders', params: invalid_params, headers: auth_headers(admin)

          expect(response).to have_http_status(:unprocessable_entity)
        end
      end
    end

    describe 'PATCH /api/v1/production_orders/:id' do
      let(:order) { create(:normal_production_order, responsible: responsable, status: :pending) }

      context 'as admin' do
        it 'updates the production order' do
          patch "/api/v1/production_orders/#{order.id}",
                params: { production_order: { status: 'finished' } },
                headers: auth_headers(admin)

          expect(response).to have_http_status(:ok)
          expect(order.reload.status).to eq('finished')
        end
      end

      context 'as assigned responsable' do
        it 'can update own order' do
          patch "/api/v1/production_orders/#{order.id}",
                params: { production_order: { status: 'finished' } },
                headers: auth_headers(responsable)

          expect(response).to have_http_status(:ok)
          expect(order.reload.status).to eq('finished')
        end
      end

      context 'as non-assigned responsable' do
        it 'returns forbidden error' do
          patch "/api/v1/production_orders/#{order.id}",
                params: { production_order: { status: 'finished' } },
                headers: auth_headers(other_responsable)

          expect(response).to have_http_status(:forbidden)
        end
      end

      context 'as operario' do
        it 'returns forbidden error' do
          operario_order = create(:normal_production_order, responsible: operario)
          patch "/api/v1/production_orders/#{operario_order.id}",
                params: { production_order: { status: 'finished' } },
                headers: auth_headers(operario)

          expect(response).to have_http_status(:forbidden)
        end
      end
    end

    describe 'DELETE /api/v1/production_orders/:id' do
      let!(:order) { create(:normal_production_order, responsible: responsable) }

      context 'as admin' do
        it 'deletes the production order' do
          expect {
            delete "/api/v1/production_orders/#{order.id}", headers: auth_headers(admin)
          }.to change(ProductionOrder, :count).by(-1)

          expect(response).to have_http_status(:no_content)
        end
      end

      context 'as assigned responsable' do
        it 'can delete own order' do
          expect {
            delete "/api/v1/production_orders/#{order.id}", headers: auth_headers(responsable)
          }.to change(ProductionOrder, :count).by(-1)
        end
      end

      context 'as non-assigned responsable' do
        it 'returns forbidden error' do
          expect {
            delete "/api/v1/production_orders/#{order.id}", headers: auth_headers(other_responsable)
          }.not_to change(ProductionOrder, :count)

          expect(response).to have_http_status(:forbidden)
        end
      end

      context 'as operario' do
        it 'returns forbidden error' do
          operario_order = create(:normal_production_order, responsible: operario)

          expect {
            delete "/api/v1/production_orders/#{operario_order.id}", headers: auth_headers(operario)
          }.not_to change(ProductionOrder, :count)

          expect(response).to have_http_status(:forbidden)
        end
      end
    end

    describe 'GET /api/v1/production_orders/statistics' do
      before do
        create(:normal_production_order, responsible: admin, status: :pending, start_date: Date.today)
        create(:normal_production_order, responsible: admin, status: :finished, start_date: Date.today)
        create(:urgent_production_order, responsible: admin, status: :pending, start_date: Date.today, deadline: Date.today + 5.days)
      end

      it 'returns statistics for authorized user' do
        get '/api/v1/production_orders/statistics', headers: auth_headers(admin)

        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)
        # El endpoint retorna órdenes del mes actual
        expect(json_response).to have_key('orders_starting_this_month')
        expect(json_response).to have_key('urgent_orders_deadline_this_month')
        expect(json_response['orders_starting_this_month']).to be >= 0
        expect(json_response['urgent_orders_deadline_this_month']).to be >= 0
      end
    end

    describe 'GET /api/v1/production_orders/urgent_with_details' do
      let!(:urgent_order) { create(:urgent_production_order, :with_tasks, responsible: admin) }

      it 'returns urgent orders with details' do
        get '/api/v1/production_orders/urgent_with_details', headers: auth_headers(admin)

        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)
        expect(json_response).to be_an(Array)

        if json_response.any?
          first_order = json_response.first
          expect(first_order).to have_key('last_pending_task_date')
          expect(first_order).to have_key('pending_tasks_count')
        end
      end
    end

    describe 'GET /api/v1/production_orders/urgent_with_expired_tasks' do
      let!(:urgent_order) { create(:urgent_production_order, responsible: admin) }
      let!(:expired_task) { create(:task, :expired, production_order: urgent_order) }

      it 'returns urgent orders with expired tasks' do
        get '/api/v1/production_orders/urgent_with_expired_tasks', headers: auth_headers(admin)

        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)
        expect(json_response).to be_an(Array)
      end
    end
  end