require "test_helper"

class HelpControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:two)
    @user.update!(getting_started_hidden_at: nil, help_progress: {})
  end

  test "requires authentication" do
    get help_path
    assert_redirected_to login_path
  end

  test "the help page lists every step" do
    log_in_as(@user)
    get help_path
    assert_response :success
    assert_includes response.body, "Finish your first quest"
    assert_includes response.body, "Try a tidy blitz"
  end

  test "Today shows one next step, and it can be hidden and brought back" do
    @user.update!(onboarded_at: Time.current)
    @user.completions.destroy_all
    log_in_as(@user)
    get root_path
    assert_includes response.body, "&quot;getting_started&quot;:{&quot;done&quot;:0"

    post hide_getting_started_path
    assert @user.reload.getting_started_hidden_at
    get root_path
    assert_includes response.body, "&quot;getting_started&quot;:null"

    post restore_getting_started_path
    assert_nil @user.reload.getting_started_hidden_at
  end

  test "using the blitz ticks the blitz step" do
    log_in_as(@user)
    task = @user.tasks.create!(title: "Wipe", duration_minutes: 2)
    post blitz_complete_path(task)
    assert @user.reload.help_progress["blitz"]
  end
end
