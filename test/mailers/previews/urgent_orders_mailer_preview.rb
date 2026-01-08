# Preview all emails at http://localhost:3000/rails/mailers/urgent_orders_mailer
class UrgentOrdersMailerPreview < ActionMailer::Preview
  # Preview this email at http://localhost:3000/rails/mailers/urgent_orders_mailer/weekly_report
  def weekly_report
    UrgentOrdersMailer.weekly_report
  end
end
