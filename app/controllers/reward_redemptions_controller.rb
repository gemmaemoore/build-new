# frozen_string_literal: true

# Marks a redeemed reward as handed over (pocket money paid, treat bought), so a
# parent can see what is still owed.
class RewardRedemptionsController < ApplicationController
  def give
    redemption = Current.user.reward_redemptions.find(params[:id])
    redemption.update!(given_at: redemption.given? ? nil : Time.current)
    redirect_to rewards_path
  end
end
