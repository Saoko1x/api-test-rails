class Task < ApplicationRecord
  # Associations
  belongs_to :production_order

  # Enum for status
  enum :status, { pending: 0, finished: 1 }

  # Validations
  validates :description, :expected_end_date, :status, presence: true

  # Scopes
  scope :pending, -> { where(status: :pending) }
  scope :finished, -> { where(status: :finished) }
  scope :expired, -> { pending.where('expected_end_date < ?', Date.today) }

  # Helper method
  def expired?
    pending? && expected_end_date < Date.today
  end
end
