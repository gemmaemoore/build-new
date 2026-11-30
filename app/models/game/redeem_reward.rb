# frozen_string_literal: true

module Game
  # Spends coins on a real-world reward. Atomic: the progress row is locked, the
  # redemption and its ledger row are written together, and an accidental double
  # tap within a few seconds is ignored rather than charged twice.
  class RedeemReward
    DOUBLE_TAP_WINDOW = 10.seconds

    Result = Struct.new(:ok, :error, :redemption, keyword_init: true) do
      def ok? = ok
    end

    def self.call(user:, reward:, at: Time.current)
      new(user, reward, at).call
    end

    def initialize(user, reward, at)
      @user = user
      @reward = reward
      @at = at
    end

    def call
      return failure(:unknown) unless @reward && @reward.user_id == @user.id

      PlayerProgress.transaction do
        progress = @user.progress
        progress.lock!

        recent = @user.reward_redemptions.where(reward_id: @reward.id).where(redeemed_at: (@at - DOUBLE_TAP_WINDOW)..).exists?
        return failure(:just_redeemed) if recent
        # A reward for a person is paid from their own coins; any other from the family pot.
        member = @reward.member
        member&.lock!
        balance = member ? member.coins : progress.coins
        return failure(:insufficient_coins) if balance < @reward.cost

        redemption = @user.reward_redemptions.create!(reward: @reward, member: member, title: @reward.title,
                                                      note: @reward.note, cost: @reward.cost, redeemed_at: @at)
        RewardTransaction.create!(user: @user, kind: "reward", reference: "redemption:#{redemption.id}", coin_delta: -@reward.cost, member: member)
        member ? member.update!(coins: member.coins - @reward.cost) : progress.update!(coins: progress.coins - @reward.cost)
        Result.new(ok: true, redemption: redemption)
      end
    end

    private
      def failure(error)
        Result.new(ok: false, error: error)
      end
  end
end
