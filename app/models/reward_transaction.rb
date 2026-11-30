# frozen_string_literal: true

# Append-only ledger of every XP/coin change. PlayerProgress holds the running
# totals; this table is the audit trail and the exactly-once guard.
class RewardTransaction < ApplicationRecord
  KINDS = %w[completion reversal purchase routine_bonus start welcome todo boss_stage boss_defeat challenge surprise blitz reward purse_return].freeze

  belongs_to :user
  belongs_to :completion, optional: true
  # Set when the coins belong to a household member's purse instead of the family pot.
  belongs_to :member, class_name: "HouseholdMember", optional: true

  validates :kind, inclusion: { in: KINDS }
end
