require 'rails_helper'

RSpec.describe ProductionOrderPolicy, type: :policy do
  let(:admin) { create(:user, :admin) }
  let(:responsable) { create(:user, :responsable) }
  let(:operario) { create(:user, :operario) }
  let(:other_responsable) { create(:user, :responsable) }

  let(:order_assigned_to_responsable) { create(:normal_production_order, responsible: responsable) }
  let(:order_assigned_to_other) { create(:normal_production_order, responsible: other_responsable) }
  let(:order_assigned_to_operario) { create(:normal_production_order, responsible: operario) }

  describe 'Scope' do
    let!(:order1) { create(:normal_production_order, responsible: responsable) }
    let!(:order2) { create(:urgent_production_order, responsible: responsable) }
    let!(:order3) { create(:normal_production_order, responsible: other_responsable) }
    let!(:order4) { create(:normal_production_order, responsible: operario) }

    context 'as admin' do
      it 'returns all production orders' do
        scope = Pundit.policy_scope!(admin, ProductionOrder)
        expect(scope.to_a).to match_array([order1, order2, order3, order4])
      end
    end

    context 'as responsable' do
      it 'returns only assigned orders' do
        scope = Pundit.policy_scope!(responsable, ProductionOrder)
        expect(scope.to_a).to match_array([order1, order2])
      end
    end

    context 'as operario' do
      it 'returns only assigned orders' do
        scope = Pundit.policy_scope!(operario, ProductionOrder)
        expect(scope.to_a).to match_array([order4])
      end
    end
  end

  describe '#index?' do
    it 'allows all authenticated users' do
      expect(Pundit.policy(admin, ProductionOrder).index?).to be true
      expect(Pundit.policy(responsable, ProductionOrder).index?).to be true
      expect(Pundit.policy(operario, ProductionOrder).index?).to be true
    end
  end

  describe '#show?' do
    context 'as admin' do
      it 'allows viewing any order' do
        expect(Pundit.policy(admin, order_assigned_to_responsable).show?).to be true
        expect(Pundit.policy(admin, order_assigned_to_other).show?).to be true
        expect(Pundit.policy(admin, order_assigned_to_operario).show?).to be true
      end
    end

    context 'as responsable' do
      it 'allows viewing assigned orders' do
        expect(Pundit.policy(responsable, order_assigned_to_responsable).show?).to be true
      end

      it 'denies viewing non-assigned orders' do
        expect(Pundit.policy(responsable, order_assigned_to_other).show?).to be false
      end
    end

    context 'as operario' do
      it 'allows viewing assigned orders' do
        expect(Pundit.policy(operario, order_assigned_to_operario).show?).to be true
      end

      it 'denies viewing non-assigned orders' do
        expect(Pundit.policy(operario, order_assigned_to_responsable).show?).to be false
      end
    end
  end

  describe '#create?' do
    context 'as admin' do
      it 'allows creating orders' do
        expect(Pundit.policy(admin, ProductionOrder.new).create?).to be true
      end
    end

    context 'as responsable' do
      it 'allows creating orders' do
        expect(Pundit.policy(responsable, ProductionOrder.new).create?).to be true
      end
    end

    context 'as operario' do
      it 'denies creating orders' do
        expect(Pundit.policy(operario, ProductionOrder.new).create?).to be false
      end
    end
  end

  describe '#update?' do
    context 'as admin' do
      it 'allows updating any order' do
        expect(Pundit.policy(admin, order_assigned_to_responsable).update?).to be true
        expect(Pundit.policy(admin, order_assigned_to_other).update?).to be true
      end
    end

    context 'as responsable' do
      it 'allows updating assigned orders' do
        expect(Pundit.policy(responsable, order_assigned_to_responsable).update?).to be true
      end

      it 'denies updating non-assigned orders' do
        expect(Pundit.policy(responsable, order_assigned_to_other).update?).to be false
      end
    end

    context 'as operario' do
      it 'denies updating even assigned orders' do
        expect(Pundit.policy(operario, order_assigned_to_operario).update?).to be false
      end
    end
  end

  describe '#destroy?' do
    context 'as admin' do
      it 'allows deleting any order' do
        expect(Pundit.policy(admin, order_assigned_to_responsable).destroy?).to be true
        expect(Pundit.policy(admin, order_assigned_to_other).destroy?).to be true
      end
    end

    context 'as responsable' do
      it 'allows deleting assigned orders' do
        expect(Pundit.policy(responsable, order_assigned_to_responsable).destroy?).to be true
      end

      it 'denies deleting non-assigned orders' do
        expect(Pundit.policy(responsable, order_assigned_to_other).destroy?).to be false
      end
    end

    context 'as operario' do
      it 'denies deleting even assigned orders' do
        expect(Pundit.policy(operario, order_assigned_to_operario).destroy?).to be false
      end
    end
  end

  describe '#statistics?' do
    it 'allows admin and responsable' do
      expect(Pundit.policy(admin, ProductionOrder).statistics?).to be true
      expect(Pundit.policy(responsable, ProductionOrder).statistics?).to be true
    end

    it 'denies operario' do
      expect(Pundit.policy(operario, ProductionOrder).statistics?).to be false
    end
  end

  describe '#urgent_with_details?' do
    it 'allows admin and responsable' do
      expect(Pundit.policy(admin, ProductionOrder).urgent_with_details?).to be true
      expect(Pundit.policy(responsable, ProductionOrder).urgent_with_details?).to be true
    end

    it 'denies operario' do
      expect(Pundit.policy(operario, ProductionOrder).urgent_with_details?).to be false
    end
  end

  describe '#urgent_with_expired_tasks?' do
    it 'allows admin and responsable' do
      expect(Pundit.policy(admin, ProductionOrder).urgent_with_expired_tasks?).to be true
      expect(Pundit.policy(responsable, ProductionOrder).urgent_with_expired_tasks?).to be true
    end

    it 'denies operario' do
      expect(Pundit.policy(operario, ProductionOrder).urgent_with_expired_tasks?).to be false
    end
  end
end
