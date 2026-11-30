require "test_helper"

class Game::PursesTest < ActiveSupport::TestCase
  setup do
    @user = users(:one)
    @user.tasks.destroy_all
    @user.progress.update!(xp: 0, coins: 0)
    @sam = @user.household_members.create!(name: "Sam")
    @alex = @user.household_members.create!(name: "Alex")
  end

  def chore(**attrs)
    @user.tasks.create!({ title: "Bins", effort: "small" }.merge(attrs))
  end

  def pot = @user.progress.reload.coins

  test "an assigned quest pays its coins into that person's purse, and its XP to the family" do
    task = chore(assignee: @sam)
    task.complete!(today: @user.today)
    assert_equal task.coins, @sam.reload.coins
    assert_equal 0, pot
    assert_equal task.xp, @user.progress.reload.xp
    assert_equal @sam, RewardTransaction.find_by!(kind: "completion").member
  end

  test "an unassigned quest fills the family pot" do
    task = chore
    task.complete!(today: @user.today)
    assert_equal task.coins, pot
    assert_equal 0, @sam.reload.coins
  end

  test "with take-turns the person who did it is paid, not the next in line" do
    task = chore(assignee: @sam, rotate: true, recurrence_kind: "completion", recurrence_interval_days: 1)
    task.complete!(today: @user.today)
    assert_equal task.coins, @sam.reload.coins
    assert_equal 0, @alex.reload.coins
    assert_equal @alex, task.reload.assignee
  end

  test "undoing a quest takes the coins back from the same purse" do
    task = chore(assignee: @sam)
    task.complete!(today: @user.today)
    task.uncomplete!
    assert_equal 0, @sam.reload.coins
    assert_equal 0, pot
    assert_equal @sam, RewardTransaction.find_by!(kind: "reversal").member
  end

  test "undo only removes what is left in the purse after spending" do
    task = chore(assignee: @sam)
    task.complete!(today: @user.today)
    @sam.update!(coins: 3)
    task.uncomplete!
    assert_equal 0, @sam.reload.coins
    assert_equal(-3, RewardTransaction.find_by!(kind: "reversal").coin_delta)
  end

  test "the pot and every purse always equal their ledger rows" do
    a = chore(assignee: @sam)
    b = chore(assignee: @alex)
    c = chore
    [ a, b, c ].each { |t| t.complete!(today: @user.today) }
    b.uncomplete!
    reward = @user.rewards.create!(title: "Treat", cost: 5, member: @sam)
    Game::RedeemReward.call(user: @user, reward: reward)

    ledger = ->(member_id) { RewardTransaction.where(user: @user, member_id: member_id).sum(:coin_delta) }
    assert_equal ledger.call(nil), pot
    assert_equal ledger.call(@sam.id), @sam.reload.coins
    assert_equal ledger.call(@alex.id), @alex.reload.coins
  end

  test "removing a person returns their coins to the family pot, and the ledger still balances" do
    task = chore(assignee: @sam)
    task.complete!(today: @user.today)
    earned = @sam.reload.coins
    assert_equal earned, Game::ReturnPurse.call(@sam)
    assert_equal 0, @sam.reload.coins
    assert_equal earned, pot
    assert_equal 0, RewardTransaction.where(user: @user, kind: "purse_return").sum(:coin_delta)

    @sam.destroy
    assert_equal earned, pot
    assert_equal pot, RewardTransaction.where(user: @user, member_id: nil).sum(:coin_delta)
  end

  test "returning an empty purse does nothing" do
    assert_equal 0, Game::ReturnPurse.call(@sam)
    assert_equal 0, RewardTransaction.where(kind: "purse_return").count
  end

  test "a game reset empties every purse" do
    @sam.update!(coins: 25)
    Onboarding::Reset.call(user: @user)
    assert_equal 0, @sam.reload.coins
  end

  test "a surprise on a child's win goes into the same purse" do
    Game::Catalog.surprises["win"]["chance"] = 1.0
    task = chore(assignee: @sam)
    completion = task.complete!(today: @user.today)
    rng = Class.new { def rand(arg = nil) = arg.is_a?(Range) ? arg.first : 0 }.new
    result = Game::Surprise.after_win(user: @user, completion: completion, rng: rng)
    assert_equal @sam, result.member
    assert_equal task.coins + result.coins, @sam.reload.coins
    assert_equal 0, pot
    assert_match "for Sam", result.summary
  end
end
