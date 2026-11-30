require "test_helper"

class Game::RedeemRewardTest < ActiveSupport::TestCase
  setup do
    @user = users(:one)
    @user.progress.update!(coins: 100)
    @reward = @user.rewards.create!(title: "Pamper evening", cost: 60, note: "bubbles")
  end

  test "spends the coins, records the redemption and a ledger row" do
    result = Game::RedeemReward.call(user: @user, reward: @reward)
    assert result.ok?
    assert_equal 40, @user.progress.reload.coins
    redemption = result.redemption
    assert_equal [ "Pamper evening", 60, "bubbles" ], [ redemption.title, redemption.cost, redemption.note ]
    row = RewardTransaction.find_by!(user: @user, kind: "reward")
    assert_equal(-60, row.coin_delta)
    assert_equal "redemption:#{redemption.id}", row.reference
  end

  test "not enough coins changes nothing" do
    @user.progress.update!(coins: 59)
    result = Game::RedeemReward.call(user: @user, reward: @reward)
    assert_not result.ok?
    assert_equal :insufficient_coins, result.error
    assert_equal 59, @user.progress.reload.coins
    assert_empty @user.reward_redemptions
  end

  test "a double tap is charged once, but a later redeem works again" do
    @user.progress.update!(coins: 200)
    first = Game::RedeemReward.call(user: @user, reward: @reward)
    again = Game::RedeemReward.call(user: @user, reward: @reward)
    assert first.ok?
    assert_equal :just_redeemed, again.error
    assert_equal 1, @user.reward_redemptions.count

    later = Game::RedeemReward.call(user: @user, reward: @reward, at: 1.minute.from_now)
    assert later.ok?
    assert_equal 2, @user.reward_redemptions.count
  end

  test "someone else's reward cannot be redeemed" do
    theirs = users(:two).rewards.create!(title: "Theirs", cost: 1)
    assert_equal :unknown, Game::RedeemReward.call(user: @user, reward: theirs).error
  end

  test "the history keeps its details after the reward is edited or removed" do
    redemption = Game::RedeemReward.call(user: @user, reward: @reward).redemption
    @reward.update!(title: "Renamed", cost: 5)
    @reward.destroy
    redemption.reload
    assert_equal "Pamper evening", redemption.title
    assert_equal 60, redemption.cost
    assert_nil redemption.reward_id
  end

  test "the person it was for is remembered" do
    sam = @user.household_members.create!(name: "Sam", coins: 80)
    pocket = @user.rewards.create!(title: "Pocket money", cost: 50, note: "£1", member: sam)
    assert_equal sam, Game::RedeemReward.call(user: @user, reward: pocket).redemption.member
  end

  test "a reward for a person is paid from their purse, not the family pot" do
    sam = @user.household_members.create!(name: "Sam", coins: 80)
    pocket = @user.rewards.create!(title: "Pocket money", cost: 50, member: sam)
    result = Game::RedeemReward.call(user: @user, reward: pocket)
    assert result.ok?
    assert_equal 30, sam.reload.coins
    assert_equal 100, @user.progress.reload.coins
    assert_equal sam, RewardTransaction.find_by!(kind: "reward").member
  end

  test "a rich family pot cannot cover a child's empty purse" do
    sam = @user.household_members.create!(name: "Sam", coins: 10)
    pocket = @user.rewards.create!(title: "Pocket money", cost: 50, member: sam)
    assert_equal :insufficient_coins, Game::RedeemReward.call(user: @user, reward: pocket).error
    assert_equal 10, sam.reload.coins
    assert_equal 100, @user.progress.reload.coins
  end
end
