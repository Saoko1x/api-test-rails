class SendWeeklyUrgentOrdersReportJob < ApplicationJob
    queue_as :default

    # Envía reporte semanal a todos los responsables que tienen órdenes urgentes con deadline próximo
    def perform
      # Obtener todos los usuarios con rol responsable o admin
      recipients = User.where(role: [:responsable, :admin])

      # Para cada responsable, verificar si tiene órdenes urgentes con deadline en la próxima semana
      recipients.each do |responsible|
        one_week_from_now = Date.today + 7.days

        urgent_orders_count = UrgentProductionOrder
          .where(responsible: responsible)
          .where('deadline <= ?', one_week_from_now)
          .where('deadline >= ?', Date.today)
          .count

        # Solo enviar email si tiene órdenes urgentes
        if urgent_orders_count > 0
          UrgentOrdersMailer.weekly_report(responsible).deliver_later
        end
      end
    end
  end