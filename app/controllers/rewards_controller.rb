# frozen_string_literal: true

# Real-world rewards bought with coins. The household chooses what is on the
# list; spending is always an explicit, confirmed tap.
class RewardsController < ApplicationController
  before_action :set_reward, only: %i[update destroy redeem]

  def index
    user = Current.user
    render inertia: "rewards/Index", props: {
      pot: user.progress.coins,
      purses: user.household_members.map { |m| { id: m.id, name: m.name, coins: m.coins } },
      rewards: user.rewards.includes(:member).map { |r| reward_json(r) },
      redemptions: user.reward_redemptions.includes(:member).newest_first.limit(20).map { |r| redemption_json(r) },
      suggestions: Game::Catalog.reward_suggestions.fetch("categories"),
      members: user.household_members.map { |m| { id: m.id, name: m.name } },
      categories: Reward::CATEGORIES
    }
  end

  def create
    reward = Current.user.rewards.build(reward_params)
    if reward.save
      redirect_to rewards_path, notice: "Added #{reward.title}."
    else
      redirect_back fallback_location: rewards_path, inertia: { errors: reward.errors.to_hash(true).transform_values(&:first) }
    end
  end

  def update
    if @reward.update(reward_params)
      redirect_to rewards_path
    else
      redirect_back fallback_location: rewards_path, inertia: { errors: @reward.errors.to_hash(true).transform_values(&:first) }
    end
  end

  def destroy
    @reward.destroy
    redirect_to rewards_path, notice: "#{@reward.title} removed from your list."
  end

  def redeem
    result = Game::RedeemReward.call(user: Current.user, reward: @reward)
    if result.ok?
      who = @reward.member ? " for #{@reward.member.name}" : ""
      redirect_to rewards_path, notice: "Enjoy: #{@reward.title}#{who}! You earned it."
    else
      message = { insufficient_coins: "Not enough coins in that purse for that one yet.",
                  just_redeemed: "That one was just claimed. Check the list below." }.fetch(result.error, "That didn't work.")
      redirect_to rewards_path, alert: message
    end
  end

  private
    def set_reward
      @reward = Current.user.rewards.find(params[:id])
    end

    def reward_params
      permitted = params.permit(:title, :cost, :note, :category, :member_id)
      permitted[:member_id] = permitted[:member_id].presence if permitted.key?(:member_id)
      permitted
    end

    def reward_json(reward)
      { id: reward.id, title: reward.title, cost: reward.cost, note: reward.note, category: reward.category,
        member_id: reward.member_id, member_name: reward.member&.name,
        balance: reward.member ? reward.member.coins : reward.user.progress.coins }
    end

    def redemption_json(redemption)
      { id: redemption.id, title: redemption.title, note: redemption.note, cost: redemption.cost,
        member_name: redemption.member&.name, redeemed_at: redemption.redeemed_at.iso8601, given: redemption.given? }
    end
end
