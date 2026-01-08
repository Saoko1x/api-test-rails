class ProductionOrder < ApplicationRecord
  # Associations
  belongs_to :responsible, class_name: 'User'
  has_many :tasks, dependent: :destroy

  # Nested attributes (para crear orden con tareas en un solo request)
  accepts_nested_attributes_for :tasks, allow_destroy: true

  # Enum for status
  enum :status, { pending: 0, finished: 1, cancelled: 2 }

  # Validations
  validates :order_number, presence: true, uniqueness: { scope: :type }
  validates :start_date, :expected_end_date, :status, presence: true
  validate :end_date_after_start_date

  # Callbacks
  before_validation :set_order_number, on: :create

  # Tell Pundit to use ProductionOrderPolicy for all subclasses (STI)
  def self.policy_class
    ProductionOrderPolicy
  end

  # Tell Pundit to use ProductionOrderPolicy for all subclasses (STI)
  def self.policy_class
    ProductionOrderPolicy
  end

  # Ransack: Define searchable attributes
  def self.ransackable_attributes(auth_object = nil)
    [
      "id",
      "type",
      "order_number",
      "start_date",
      "expected_end_date",
      "responsible_id",
      "status",
      "deadline",
      "created_at",
      "updated_at"
    ]
  end

  # Ransack: Define searchable associations
  def self.ransackable_associations(auth_object = nil)
    ["responsible", "tasks"]
  end

  private

  def set_order_number
  return if order_number.present?

    # Auto-increment por tipo (STI)
    last_order = self.class.maximum(:order_number) || 0
    self.order_number = last_order + 1
  end

  def end_date_after_start_date
    return if start_date.blank? || expected_end_date.blank?

    if expected_end_date < start_date
      errors.add(:expected_end_date, "must be after start date")
    end
  end
end
