class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable,
         :jwt_authenticatable, jwt_revocation_strategy: JwtDenylist

  enum :role, { operario: 0, responsable: 1, admin: 2 }
  validates :name, presence: true

  # Associations
  has_many :production_orders, foreign_key: 'responsible_id', dependent: :restrict_with_error

  def self.ransackable_attributes(auth_object = nil)
    ["id", "email", "name", "role", "created_at", "updated_at"]
  end
end
