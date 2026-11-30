require "test_helper"

class TasksControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    @task = tasks(:wipe_counters)
    @weekly = tasks(:laundry_weekly)
  end

  test "requires authentication" do
    post tasks_path, params: { title: "x" }
    assert_redirected_to login_path
  end

  test "creates a task for the current user" do
    log_in_as(@user)
    assert_difference -> { @user.tasks.count }, 1 do
      post tasks_path, params: { title: "Water plants", room: "garden", effort: "tiny", duration_minutes: 4 }
    end
    assert_redirected_to quests_path
    assert_equal "garden", @user.tasks.find_by!(title: "Water plants").room
  end

  test "creates a calendar-recurring task" do
    log_in_as(@user)
    post tasks_path, params: { title: "PE kit", recurrence_kind: "calendar", recurrence_weekdays: [ "4" ] }
    task = @user.tasks.find_by!(title: "PE kit")
    assert_equal [ 4 ], task.recurrence_weekdays
    assert_equal 4, task.next_due_on.wday
  end

  test "rejects an invalid task" do
    log_in_as(@user)
    assert_no_difference -> { Task.count } do
      post tasks_path, params: { title: "", duration_minutes: 0 }
    end
    assert_response :redirect
  end

  test "edits a task" do
    log_in_as(@user)
    patch task_path(@task), params: { title: "Wipe all worktops", duration_minutes: 8 }
    assert_equal "Wipe all worktops", @task.reload.title
    assert_equal 8, @task.duration_minutes
  end

  test "completes and undoes a task" do
    log_in_as(@user)
    assert_difference -> { Completion.count }, 1 do
      post complete_task_path(@task)
    end
    assert_response :redirect
    assert @task.reload.completed_at
    post uncomplete_task_path(@task)
    assert_nil @task.reload.completed_at
  end

  test "completing twice records only one completion" do
    log_in_as(@user)
    assert_difference -> { Completion.count }, 1 do
      2.times { post complete_task_path(@task) }
    end
  end

  test "skip and defer never create completions" do
    log_in_as(@user)
    assert_no_difference -> { Completion.count } do
      post skip_task_path(@weekly)
      post defer_task_path(@task), params: { days: 2 }
    end
    assert_not @task.reload.available_on?(@user.today)
  end

  test "deleting a task with no history removes it" do
    log_in_as(@user)
    assert_difference -> { Task.count }, -1 do
      delete task_path(@task)
    end
  end

  test "deleting a task with history archives it" do
    log_in_as(@user)
    post complete_task_path(@weekly)
    assert_no_difference -> { Task.count } do
      delete task_path(@weekly)
    end
    assert_equal "archived", @weekly.reload.status
  end

  test "cannot touch another user's task" do
    log_in_as(@user)
    other = tasks(:other_users_task)
    patch task_path(other), params: { title: "hacked" }
    assert_response :not_found
    post complete_task_path(other)
    assert_response :not_found
    delete task_path(other)
    assert_response :not_found
    assert_equal "Not yours", other.reload.title
  end

  test "completing a quest awards rewards and shows the victory once" do
    log_in_as(@user)
    post complete_task_path(@task)
    assert_equal 15, @user.progress.xp
    assert_equal 8, @user.progress.coins

    follow_redirect!
    assert_includes response.body, "Counter Goblins"
    assert_includes response.body, "victory"
  end

  test "double-posting a completion awards once" do
    log_in_as(@user)
    2.times { post complete_task_path(@task) }
    assert_equal 15, @user.progress.xp
    assert_equal 1, RewardTransaction.where(kind: "completion").count
  end

  test "undoing a completion takes the rewards back" do
    log_in_as(@user)
    post complete_task_path(@task)
    post uncomplete_task_path(@task)
    assert_equal 0, @user.progress.xp
    assert_equal 0, @user.progress.coins
  end

  test "skipping and deferring award nothing" do
    log_in_as(@user)
    post skip_task_path(@weekly)
    post defer_task_path(@task)
    assert_equal 0, @user.progress.xp
    assert_equal 0, RewardTransaction.count
  end

  test "pages include the player's level and coins" do
    log_in_as(@user)
    post complete_task_path(@task)
    get quests_path
    assert_includes response.body, "xp_into_level"
  end

  test "a chore can be assigned to my household member but not someone else's" do
    log_in_as(users(:one))
    task = users(:one).tasks.create!(title: "Bins")
    mine = users(:one).household_members.create!(name: "Sam")
    theirs = users(:two).household_members.create!(name: "Stranger")

    patch task_path(task), params: { assignee_id: mine.id, rotate: true }
    assert_equal mine, task.reload.assignee
    assert task.rotate

    patch task_path(task), params: { assignee_id: theirs.id }
    assert_equal mine, task.reload.assignee
  end

  test "the victory payload carries progress, the next easy win and any surprise" do
    log_in_as(users(:one))
    users(:one).tasks.destroy_all
    first = users(:one).tasks.create!(title: "First", duration_minutes: 4)
    users(:one).tasks.create!(title: "Next up", duration_minutes: 2)
    post complete_task_path(first)
    victory = flash[:victory]
    assert_equal "Next up", victory[:next_quest][:title]
    assert_equal 1, victory[:wins_today]
    assert_operator victory[:xp_to_next], :>, 0
    assert victory.key?(:surprise)
  end

  test "tiny steps come back as JSON, only for my own tasks" do
    log_in_as(users(:one))
    mine = users(:one).tasks.create!(title: "Wipe sides", room: "kitchen")
    get tiny_steps_task_path(mine)
    assert_response :success
    assert_operator JSON.parse(response.body)["steps"].size, :>=, 4

    get tiny_steps_task_path(users(:two).tasks.create!(title: "Theirs"))
    assert_response :not_found
  end

  test "splitting redirects to the new boss battle; repeating chores are refused" do
    log_in_as(users(:one))
    one_off = users(:one).tasks.create!(title: "Declutter the desk", room: "office")
    post split_task_path(one_off)
    assert_redirected_to boss_battle_path(users(:one).boss_battles.order(:id).last)

    daily = users(:one).tasks.create!(title: "Wipe sides", recurrence_kind: "completion", recurrence_interval_days: 1)
    post split_task_path(daily)
    assert_match "can't be split", flash[:alert]
    assert Task.exists?(daily.id)

    post split_task_path(users(:two).tasks.create!(title: "Theirs"))
    assert_response :not_found
  end

  test "finishing a quest assigned to a child pays their purse and the win says so" do
    log_in_as(users(:one))
    users(:one).tasks.destroy_all
    sam = users(:one).household_members.create!(name: "Sam")
    task = users(:one).tasks.create!(title: "Tidy toys", effort: "small", assignee: sam)
    pot = users(:one).progress.reload.coins
    post complete_task_path(task)
    assert_equal task.coins, sam.reload.coins
    assert_equal pot, users(:one).progress.reload.coins
    assert_equal "Sam", flash[:victory][:purse_name]
  end
end
