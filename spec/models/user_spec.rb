require 'rails_helper'

  RSpec.describe User, type: :model do
    describe 'validations' do
      it 'is valid with valid attributes' do
        user = build(:user)
        expect(user).to be_valid
      end

      it 'requires an email' do
        user = build(:user, email: nil)
        expect(user).not_to be_valid
        expect(user.errors[:email]).to include("can't be blank")
      end

      it 'requires a unique email' do
        create(:user, email: 'test@test.com')
        user = build(:user, email: 'test@test.com')
        expect(user).not_to be_valid
        expect(user.errors[:email]).to include('has already been taken')
      end

      it 'requires a name' do
        user = build(:user, name: nil)
        expect(user).not_to be_valid
        expect(user.errors[:name]).to include("can't be blank")
      end

      it 'requires a password' do
        user = build(:user, password: nil)
        expect(user).not_to be_valid
        expect(user.errors[:password]).to include("can't be blank")
      end
    end

    describe 'enums' do
      it 'defines role enum' do
        expect(User.roles).to eq({ 'operario' => 0, 'responsable' => 1, 'admin' => 2 })
      end

      it 'can create an admin user' do
        user = create(:user, :admin)
        expect(user.admin?).to be true
        expect(user.responsable?).to be false
        expect(user.operario?).to be false
      end

      it 'can create a responsable user' do
        user = create(:user, :responsable)
        expect(user.responsable?).to be true
        expect(user.admin?).to be false
      end

      it 'defaults to operario role' do
        user = create(:user)
        expect(user.operario?).to be true
      end
    end

    describe 'associations' do
      it 'has many production_orders' do
        association = described_class.reflect_on_association(:production_orders)
        expect(association.macro).to eq :has_many
        expect(association.options[:foreign_key]).to eq 'responsible_id'
      end

      it 'restricts deletion if has production orders' do
        user = create(:user, :responsable)
        create(:normal_production_order, responsible: user)

        expect { user.destroy }.not_to change(User, :count)
      end
    end
  end