class UrgentOrdersMailer < ApplicationMailer
    default from: 'noreply@production-api.com'

    # Envía reporte semanal de órdenes urgentes al responsable
    def weekly_report(responsible)
      @responsible = responsible

      # Obtener órdenes urgentes del responsable con deadline en la próxima semana
      one_week_from_now = Date.today + 7.days
      @urgent_orders = UrgentProductionOrder
        .where(responsible: @responsible)
        .where('deadline <= ?', one_week_from_now)
        .where('deadline >= ?', Date.today)
        .includes(:tasks)
        .order(:deadline)

      # Calcular estadísticas
      @total_orders = @urgent_orders.count
      @orders_with_pending_tasks = @urgent_orders.joins(:tasks).where(tasks: { status: 0 }).distinct.count

      mail(
        to: @responsible.email,
        subject: "Reporte Semanal: #{@total_orders} Órdenes Urgentes con Fecha Límite"
      )
    end
  end