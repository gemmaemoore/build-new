require "test_helper"

class RewardsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    @user.progress.update!(coins: 200)
  end

  test "requires authentication" do
    get rewards_path
    assert_redirected_to login_path
    post rewards_path, params: { title: "x", cost: 5 }
    assert_redirected_to login_path
  end

  test "the page lists my rewards and the ideas, not other people's" do
    @user.rewards.create!(title: "Facial", cost: 300)
    users(:two).rewards.create!(title: "Not mine", cost: 10)
    log_in_as(@user)
    get rewards_path
    assert_response :success
    assert_includes response.body, "Facial"
    assert_includes response.body, "Pamper evening"
    assert_not_includes response.body, "Not mine"
  end

  test "adding, editing and removing a reward" do
    log_in_as(@user)
    post rewards_path, params: { title: "Sweet treat", cost: 30, note: " from the shop ", category: "treat" }
    reward = @user.rewards.find_by!(title: "Sweet treat")
    assert_equal "from the shop", reward.note

    patch reward_path(reward), params: { title: "Sweet treat", cost: 45 }
    assert_equal 45, reward.reload.cost

    delete reward_path(reward)
    assert_not Reward.exists?(reward.id)
  end

  test "bad input is refused with a message" do
    log_in_as(@user)
    assert_no_difference -> { @user.rewards.count } do
      post rewards_path, params: { title: "", cost: 0 }
    end
    follow_redirect!
    assert_includes response.body, "&quot;title&quot;"
  end

  test "a reward can be for a household member but not a stranger" do
    sam = @user.household_members.create!(name: "Sam")
    stranger = users(:two).household_members.create!(name: "Stranger")
    log_in_as(@user)
    post rewards_path, params: { title: "Pocket money", cost: 50, member_id: sam.id }
    assert_equal sam, @user.rewards.find_by!(title: "Pocket money").member
    assert_no_difference -> { @user.rewards.count } do
      post rewards_path, params: { title: "Sneaky", cost: 5, member_id: stranger.id }
    end
  end

  test "redeeming spends the coins and says so" do
    reward = @user.rewards.create!(title: "Sweet treat", cost: 30)
    log_in_as(@user)
    post redeem_reward_path(reward)
    assert_redirected_to rewards_path
    assert_match "Enjoy: Sweet treat", flash[:notice]
    assert_equal 170, @user.progress.reload.coins
  end

  test "redeeming without enough coins is refused kindly" do
    reward = @user.rewards.create!(title: "Day out", cost: 400)
    log_in_as(@user)
    post redeem_reward_path(reward)
    assert_match "Not enough coins", flash[:alert]
    assert_equal 200, @user.progress.reload.coins
  end

  test "a double tap only charges once" do
    reward = @user.rewards.create!(title: "Sweet treat", cost: 30)
    log_in_as(@user)
    2.times { post redeem_reward_path(reward) }
    assert_equal 170, @user.progress.reload.coins
  end

  test "other people's rewards cannot be redeemed, changed or removed" do
    theirs = users(:two).rewards.create!(title: "Theirs", cost: 5)
    log_in_as(@user)
    post redeem_reward_path(theirs)
    assert_response :not_found
    patch reward_path(theirs), params: { title: "Mine now" }
    assert_response :not_found
    delete reward_path(theirs)
    assert_response :not_found
  end

  test "a redemption can be marked given and un-marked" do
    reward = @user.rewards.create!(title: "Pocket money", cost: 50, note: "£1")
    log_in_as(@user)
    post redeem_reward_path(reward)
    redemption = @user.reward_redemptions.last
    post give_reward_redemption_path(redemption)
    assert redemption.reload.given?
    post give_reward_redemption_path(redemption)
    assert_not redemption.reload.given?

    post give_reward_redemption_path(users(:two).reward_redemptions.create!(title: "x", cost: 1, redeemed_at: Time.current))
    assert_response :not_found
  end

  test "Today points at the next real reward" do
    @user.rewards.create!(title: "Sweet treat", cost: 500)
    log_in_as(@user)
    get root_path
    assert_includes response.body, "&quot;next_reward&quot;:{&quot;title&quot;:&quot;Sweet treat&quot;"
  end

  test "the page shows the family pot and each purse, and a child's reward uses their purse" do
    sam = @user.household_members.create!(name: "Sam", coins: 20)
    pocket = @user.rewards.create!(title: "Pocket money", cost: 50, member: sam)
    log_in_as(@user)
    get rewards_path
    assert_includes response.body, "&quot;pot&quot;:200"
    assert_includes response.body, "&quot;purses&quot;:[{&quot;id&quot;:#{sam.id},&quot;name&quot;:&quot;Sam&quot;,&quot;coins&quot;:20}]"
    assert_includes response.body, "&quot;balance&quot;:20"

    post redeem_reward_path(pocket)
    assert_match "Not enough coins in that purse", flash[:alert]
    assert_equal 200, @user.progress.reload.coins
    sam.update!(coins: 60)
    post redeem_reward_path(pocket)
    assert_match "Enjoy: Pocket money for Sam", flash[:notice]
    assert_equal 10, sam.reload.coins
    assert_equal 200, @user.progress.reload.coins
  end

  test "Today aims at the reward closest to affordable, using the right purse" do
    sam = @user.household_members.create!(name: "Sam", coins: 45)
    @user.rewards.create!(title: "Day out", cost: 400)
    @user.rewards.create!(title: "Pocket money", cost: 50, member: sam)
    log_in_as(@user)
    get root_path
    assert_includes response.body, "&quot;title&quot;:&quot;Pocket money&quot;"
    assert_includes response.body, "&quot;coins_needed&quot;:5"
    assert_includes response.body, "&quot;for_name&quot;:&quot;Sam&quot;"
  end
end
