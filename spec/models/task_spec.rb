require 'rails_helper'

  RSpec.describe Task, type: :model do
    describe 'validations' do
      it 'is valid with valid attributes' do
        task = build(:task)
        expect(task).to be_valid
      end

      it 'requires a description' do
        task = build(:task, description: nil)
        expect(task).not_to be_valid
        expect(task.errors[:description]).to include("can't be blank")
      end

      it 'requires an expected_end_date' do
        task = build(:task, expected_end_date: nil)
        expect(task).not_to be_valid
        expect(task.errors[:expected_end_date]).to include("can't be blank")
      end

      it 'requires a production_order' do
        task = build(:task, production_order: nil)
        expect(task).not_to be_valid
      end
    end

    describe 'enums' do
      it 'defines status enum' do
        expect(Task.statuses).to eq({ 'pending' => 0, 'finished' => 1 })
      end

      it 'defaults to pending status' do
        task = create(:task)
        expect(task.pending?).to be true
      end

      it 'can change to finished' do
        task = create(:task)
        task.finished!
        expect(task.finished?).to be true
      end
    end

    describe 'associations' do
      it 'belongs to production_order' do
        association = described_class.reflect_on_association(:production_order)
        expect(association.macro).to eq :belongs_to
      end
    end

    describe 'scopes' do
      let!(:pending_task) { create(:task, :pending) }
      let!(:finished_task) { create(:task, :finished) }
      let!(:expired_task) { create(:task, :expired) }

      it 'filters pending tasks' do
        expect(Task.pending).to include(pending_task, expired_task)
        expect(Task.pending).not_to include(finished_task)
      end

      it 'filters finished tasks' do
        expect(Task.finished).to include(finished_task)
        expect(Task.finished).not_to include(pending_task)
      end

      it 'filters expired tasks' do
        expect(Task.expired).to include(expired_task)
        expect(Task.expired).not_to include(pending_task, finished_task)
      end
    end

    describe '#expired?' do
      it 'returns true for pending task with past date' do
        task = create(:task, :expired)
        expect(task.expired?).to be true
      end

      it 'returns false for pending task with future date' do
        task = create(:task, :pending, expected_end_date: Date.today + 1.day)
        expect(task.expired?).to be false
      end

      it 'returns false for finished task even with past date' do
        task = create(:task, :finished, expected_end_date: Date.today - 1.day)
        expect(task.expired?).to be false
      end
    end
  end