require 'rails_helper'

  RSpec.describe ProductionOrder, type: :model do
    describe 'validations' do
      it 'is valid with valid attributes' do
        order = build(:normal_production_order)
        expect(order).to be_valid
      end

      it 'requires a start_date' do
        order = build(:normal_production_order, start_date: nil)
        expect(order).not_to be_valid
        expect(order.errors[:start_date]).to include("can't be blank")
      end

      it 'requires an expected_end_date' do
        order = build(:normal_production_order, expected_end_date: nil)
        expect(order).not_to be_valid
        expect(order.errors[:expected_end_date]).to include("can't be blank")
      end

      it 'validates end_date is after start_date' do
        order = build(:normal_production_order,
          start_date: Date.today,
          expected_end_date: Date.today - 1.day
        )
        expect(order).not_to be_valid
        expect(order.errors[:expected_end_date]).to include('must be after start date')
      end

      it 'requires a responsible' do
        order = build(:normal_production_order, responsible: nil)
        expect(order).not_to be_valid
      end
    end

    describe 'order_number auto-increment' do
      it 'auto-generates order_number on create' do
        order = create(:normal_production_order)
        expect(order.order_number).to eq(1)
      end

      it 'increments order_number for same type' do
        create(:normal_production_order)
        order2 = create(:normal_production_order)
        expect(order2.order_number).to eq(2)
      end

      it 'has separate numbering for Normal and Urgent orders' do
        normal1 = create(:normal_production_order)
        urgent1 = create(:urgent_production_order)
        normal2 = create(:normal_production_order)
        urgent2 = create(:urgent_production_order)

        expect(normal1.order_number).to eq(1)
        expect(normal2.order_number).to eq(2)
        expect(urgent1.order_number).to eq(1)
        expect(urgent2.order_number).to eq(2)
      end

      it 'validates uniqueness of order_number scoped by type' do
        order1 = create(:normal_production_order)
        order2 = build(:normal_production_order, order_number: order1.order_number)

        expect(order2).not_to be_valid
        expect(order2.errors[:order_number]).to include('has already been taken')
      end
    end

    describe 'enums' do
      it 'defines status enum' do
        expect(ProductionOrder.statuses).to eq({ 'pending' => 0, 'finished' => 1, 'cancelled' => 2 })
      end

      it 'defaults to pending status' do
        order = create(:normal_production_order)
        expect(order.pending?).to be true
      end

      it 'can change status' do
        order = create(:normal_production_order)
        order.finished!
        expect(order.finished?).to be true
      end
    end

    describe 'associations' do
      it 'belongs to responsible (User)' do
        association = described_class.reflect_on_association(:responsible)
        expect(association.macro).to eq :belongs_to
        expect(association.class_name).to eq 'User'
      end

      it 'has many tasks' do
        association = described_class.reflect_on_association(:tasks)
        expect(association.macro).to eq :has_many
        expect(association.options[:dependent]).to eq :destroy
      end

      it 'destroys tasks when order is destroyed' do
        order = create(:normal_production_order, :with_tasks)
        expect { order.destroy }.to change(Task, :count).by(-3)
      end
    end

    describe 'nested attributes' do
      it 'creates order with tasks' do
        responsible = create(:user, :responsable)

        expect {
          ProductionOrder.create!(
            type: 'NormalProductionOrder',
            start_date: Date.today,
            expected_end_date: Date.today + 7.days,
            responsible: responsible,
            tasks_attributes: [
              { description: 'Task 1', expected_end_date: Date.today + 2.days },
              { description: 'Task 2', expected_end_date: Date.today + 4.days }
            ]
          )
        }.to change(Task, :count).by(2)
      end
    end

    describe 'STI' do
      it 'creates NormalProductionOrder' do
        order = create(:normal_production_order)
        expect(order.type).to eq('NormalProductionOrder')
        expect(order).to be_a(NormalProductionOrder)
      end

      it 'creates UrgentProductionOrder' do
        order = create(:urgent_production_order)
        expect(order.type).to eq('UrgentProductionOrder')
        expect(order).to be_a(UrgentProductionOrder)
      end
    end
  end