require 'rails_helper'

  RSpec.describe UrgentProductionOrder, type: :model do
    describe 'validations' do
      it 'requires a deadline' do
        order = build(:urgent_production_order, deadline: nil)
        expect(order).not_to be_valid
        expect(order.errors[:deadline]).to include("can't be blank")
      end

      it 'is valid with deadline' do
        order = build(:urgent_production_order)
        expect(order).to be_valid
        expect(order.deadline).not_to be_nil
      end
    end

    describe 'inheritance' do
      it 'inherits from ProductionOrder' do
        expect(UrgentProductionOrder.superclass).to eq(ProductionOrder)
      end

      it 'uses ProductionOrderPolicy for Pundit' do
        expect(UrgentProductionOrder.policy_class).to eq(ProductionOrderPolicy)
      end
    end
  end