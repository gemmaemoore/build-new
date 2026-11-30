# frozen_string_literal: true

module Game
  # When someone leaves the household list, their coins go back to the family pot
  # (two ledger rows, so both balances stay auditable) and nothing disappears.
  class ReturnPurse
    def self.call(member)
      user = member.user
      PlayerProgress.transaction do
        progress = user.progress
        progress.lock!
        member.lock!
        coins = member.coins
        next 0 unless coins.positive?

        RewardTransaction.create!(user: user, kind: "purse_return", coin_delta: -coins, member: member)
        RewardTransaction.create!(user: user, kind: "purse_return", coin_delta: coins)
        member.update!(coins: 0)
        progress.update!(coins: progress.coins + coins)
        coins
      end
    end
  end
end
