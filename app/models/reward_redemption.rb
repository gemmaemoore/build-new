# frozen_string_literal: true

# One time a reward was bought with coins. Title, price and person are copied so
# the history stays right even if the reward is later edited or removed.
class RewardRedemption < ApplicationRecord
  belongs_to :user
  belongs_to :reward, optional: true
  belongs_to :member, class_name: "HouseholdMember", optional: true

  scope :newest_first, -> { order(redeemed_at: :desc, id: :desc) }

  def given?
    given_at.present?
  end
end
