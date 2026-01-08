  module Api
    module V1
      class ProductionOrdersController < BaseController
        before_action :set_production_order, only: [:show, :update, :destroy]

        # GET /api/v1/production_orders
        def index
          # Aplicar scope de Pundit (filtra por permisos)
          @q = policy_scope(ProductionOrder).ransack(params[:q])

          # Aplicar filtros de Ransack y paginar
          @production_orders = @q.result
                           .includes(:responsible, :tasks)
                           .page(params[:page])
                           .per(params[:per_page] || 10)

          render json: {
            data: @production_orders.as_json(
              include: {
                responsible: { only: [:id, :name, :email] },
                tasks: { only: [:id, :description, :expected_end_date, :status] }
              }
            ),
            meta: {
              current_page: @production_orders.current_page,
              total_pages: @production_orders.total_pages,
              total_count: @production_orders.total_count,
              per_page: @production_orders.limit_value
            }
          }
        end

        # GET /api/v1/production_orders/:id
        def show
          authorize @production_order

          render json: @production_order.as_json(
            include: {
              responsible: { only: [:id, :name, :email] },
              tasks: { only: [:id, :description, :expected_end_date, :status] }
            }
          )
        end

        # POST /api/v1/production_orders
        def create
          @production_order = ProductionOrder.new(production_order_params)
          authorize @production_order

          if @production_order.save
            render json: @production_order.as_json(include: :tasks), status: :created
          else
            render json: { errors: @production_order.errors.full_messages }, status: :unprocessable_entity
          end
        end

        # PATCH/PUT /api/v1/production_orders/:id
        def update
          authorize @production_order

          if @production_order.update(production_order_params)
            render json: @production_order.as_json(include: :tasks)
          else
            render json: { errors: @production_order.errors.full_messages }, status: :unprocessable_entity
          end
        end

        # DELETE /api/v1/production_orders/:id
        def destroy
          authorize @production_order

          @production_order.destroy
          head :no_content
        end

        # GET /api/v1/production_orders/statistics
        def statistics
          authorize ProductionOrder, :statistics?

          current_month = Date.current.beginning_of_month..Date.current.end_of_month

          stats = {
            orders_starting_this_month: policy_scope(ProductionOrder).where(start_date: current_month).count,
            urgent_orders_deadline_this_month: policy_scope(UrgentProductionOrder).where(deadline: current_month).count
          }

          render json: stats
        end

        # GET /api/v1/production_orders/urgent_with_details
        def urgent_with_details
          authorize ProductionOrder, :urgent_with_details?

          @urgent_orders = policy_scope(UrgentProductionOrder)
            .select(
              'production_orders.*',
              '(SELECT MAX(expected_end_date) FROM tasks WHERE tasks.production_order_id = production_orders.id AND tasks.status = 0) AS last_pending_task_date',
              '(SELECT COUNT(*) FROM tasks WHERE tasks.production_order_id = production_orders.id AND tasks.status = 0) AS pending_tasks_count',
              '(SELECT COUNT(*) FROM tasks WHERE tasks.production_order_id = production_orders.id AND tasks.status = 1) AS finished_tasks_count',
              '(SELECT COUNT(*) FROM tasks WHERE tasks.production_order_id = production_orders.id) AS total_tasks_count'
            )
            .includes(:responsible, :tasks)

          result = @urgent_orders.map do |order|
            total_tasks = order.attributes['total_tasks_count'] || 0
            finished_tasks = order.attributes['finished_tasks_count'] || 0
            completion_percentage = total_tasks > 0 ? (finished_tasks.to_f / total_tasks * 100).round(2) : 0

            {
              id: order.id,
              order_number: order.order_number,
              start_date: order.start_date,
              expected_end_date: order.expected_end_date,
              deadline: order.deadline,
              status: order.status,
              responsible: {
                id: order.responsible.id,
                name: order.responsible.name,
                email: order.responsible.email
              },
              last_pending_task_date: order.attributes['last_pending_task_date'],
              pending_tasks_count: order.attributes['pending_tasks_count'] || 0,
              finished_tasks_count: finished_tasks,
              completion_percentage: completion_percentage
            }
          end

          render json: result
        end

        # GET /api/v1/production_orders/urgent_with_expired_tasks
        def urgent_with_expired_tasks
          @urgent_orders = UrgentProductionOrder
            .joins(:tasks)
            .where('tasks.status = ? AND tasks.expected_end_date < ?', 0, Date.today)
            .distinct
            .includes(:responsible, :tasks)

          render json: @urgent_orders.as_json(
            include: {
              responsible: { only: [:id, :name, :email] },
              tasks: {
                only: [:id, :description, :expected_end_date, :status],
                methods: [:expired?]
              }
            }
          )
        end

        private

        def set_production_order
          @production_order = ProductionOrder.find(params[:id])
        end

        def production_order_params
          params.require(:production_order).permit(
            :type,
            :start_date,
            :expected_end_date,
            :responsible_id,
            :status,
            :deadline,
            tasks_attributes: [:id, :description, :expected_end_date, :status, :_destroy]
          )
        end
      end
    end
  end