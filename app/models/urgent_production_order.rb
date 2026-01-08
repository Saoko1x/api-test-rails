class UrgentProductionOrder < ProductionOrder
    validates :deadline, presence: true
end