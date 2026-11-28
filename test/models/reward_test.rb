require "test_helper"

class RewardTest < ActiveSupport::TestCase
  setup { @user = users(:one) }

  test "needs a title and a sensible price" do
    assert_not @user.rewards.build(title: " ", cost: 10).valid?
    assert_not @user.rewards.build(title: "x", cost: 0).valid?
    assert_not @user.rewards.build(title: "x", cost: 99_999).valid?
    assert @user.rewards.build(title: "x", cost: 10).valid?
  end

  test "can only be for someone in your own household" do
    stranger = users(:two).household_members.create!(name: "Stranger")
    assert_not @user.rewards.build(title: "x", cost: 10, member: stranger).valid?
  end

  test "the list has a limit" do
    Reward::MAX_PER_USER.times { |i| @user.rewards.create!(title: "R#{i}", cost: 5) }
    assert_not @user.rewards.build(title: "one more", cost: 5).valid?
  end

  test "every suggestion is valid" do
    Game::Catalog.reward_suggestions["categories"].each do |group|
      assert_includes Reward::CATEGORIES, group["key"]
      group["items"].each { |i| assert @user.rewards.build(title: i["title"], cost: i["cost"], note: i["note"], category: group["key"]).valid?, i["title"] }
    end
  end
end
