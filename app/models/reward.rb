# frozen_string_literal: true

# A real-world reward the household has chosen ("Pamper evening", "Pocket money
# £1") with a coin price. Optionally for one person. Spending is recorded as a
# RewardRedemption; the player always decides what is on the list.
class Reward < ApplicationRecord
  CATEGORIES = %w[treat pamper fun kids custom].freeze
  MAX_PER_USER = 30

  belongs_to :user
  belongs_to :member, class_name: "HouseholdMember", optional: true
  has_many :redemptions, class_name: "RewardRedemption", dependent: :nullify

  validates :title, presence: true, length: { maximum: 80 }
  validates :cost, numericality: { only_integer: true, in: 1..5000 }
  validates :note, length: { maximum: 60 }
  validates :category, inclusion: { in: CATEGORIES }
  validate :member_is_mine
  validate :within_limit, on: :create

  before_validation do
    self.title = title.to_s.squish
    self.note = note.to_s.squish.presence
  end

  private
    def member_is_mine
      errors.add(:member, "must be someone in your household") if member && member.user_id != user_id
    end

    def within_limit
      errors.add(:base, "That's plenty of rewards (up to #{MAX_PER_USER}). Remove one to add another.") if user && user.rewards.count >= MAX_PER_USER
    end
end
