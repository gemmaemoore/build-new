require "test_helper"

class Habits::GettingStartedTest < ActiveSupport::TestCase
  setup do
    @user = users(:two)
    @user.completions.destroy_all
    @user.tasks.destroy_all
    @user.rewards.destroy_all
    @user.boss_battles.destroy_all
    @user.household_members.destroy_all
    @user.update!(help_progress: {}, getting_started_hidden_at: nil)
  end

  def steps = Habits::GettingStarted.new(@user).steps.index_by(&:key).transform_values(&:done)

  test "a new person starts at step one, with one next step shown" do
    result = Habits::GettingStarted.call(@user)
    assert_equal 0, result[:done]
    assert_equal 6, result[:total]
    assert_equal "first_quest", result[:next][:key]
    assert_equal 1, result[:next][:position]
  end

  test "the step number is its place in the list, not how many are done" do
    @user.rewards.create!(title: "Treat", cost: 5)
    @user.household_members.create!(name: "Sam")
    result = Habits::GettingStarted.call(@user)
    assert_equal 2, result[:done]
    assert_equal "first_quest", result[:next][:key]
    assert_equal 1, result[:next][:position]
  end

  test "steps tick themselves off from what the person does" do
    task = @user.tasks.create!(title: "Wipe")
    task.complete!(today: @user.today)
    assert steps["first_quest"]

    Game::Surprise.daily(user: @user)
    assert steps["lucky"]

    @user.mark_tried!(:blitz)
    assert steps["blitz"]

    @user.rewards.create!(title: "Treat", cost: 5)
    @user.household_members.create!(name: "Sam")
    BossBattle.build_for(@user, title: "x", monster_key: "toy_swarm", stage_titles: %w[a b c]).save!
    assert steps.values.all?
    assert_nil Habits::GettingStarted.call(@user), "nothing to show once everything is done"
  end

  test "the next step is always the first one still to do" do
    @user.tasks.create!(title: "Wipe").complete!(today: @user.today)
    assert_equal "lucky", Habits::GettingStarted.call(@user)[:next][:key]
    @user.rewards.create!(title: "Treat", cost: 5)
    assert_equal "lucky", Habits::GettingStarted.call(@user)[:next][:key]
  end

  test "hiding it hides it" do
    @user.update!(getting_started_hidden_at: Time.current)
    assert_nil Habits::GettingStarted.call(@user)
  end

  test "a blitz marks itself tried only once" do
    @user.mark_tried!(:blitz)
    @user.mark_tried!(:blitz)
    assert_equal({ "blitz" => true }, @user.reload.help_progress)
  end
end
