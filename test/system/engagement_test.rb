require "application_system_test_case"

class EngagementTest < ApplicationSystemTestCase
  setup do
    visit login_path
    js_fill find_field("Email"), users(:one).email
    js_fill find_field("Password"), "password"
    js_click find_button("Log in")
    assert_current_path root_path
  end

  test "add, tick, edit and delete a quick to-do" do
    visit todos_path
    js_fill find_field("New to-do"), "Call the plumber"
    js_click find_button("Add")
    assert_text "Call the plumber"

    js_click find_field("Mark done: Call the plumber", visible: :all)
    assert_text "Done! +2 XP"
    assert_selector "[aria-label='Done'] p.line-through", text: "Call the plumber"

    js_click find_button("Delete Call the plumber")
    assert_no_text "Call the plumber"
  end

  test "start a boss battle from a template and clear a stage" do
    visit new_boss_battle_path
    assert_text "Start from a template"
    js_click find_button("Start the battle")
    assert_text "Slay the clutter pile"
    assert_text "100 / 100 HP"

    js_click find_field("Stage 1. Clear one surface completely", visible: :all)
    assert_text "Stage cleared!"
    assert_text "80 / 100 HP"
  end

  test "a room boss stacks that room's chores into one battle" do
    user = users(:one)
    user.tasks.destroy_all
    %w[A B].each { |t| user.tasks.create!(title: "Kitchen #{t}", room: "kitchen", room_label: "Kitchen") }
    user.tasks.create!(title: "Bath", room: "bathroom", room_label: "Bathroom")
    visit new_boss_battle_path
    js_click find_button("Kitchen")
    assert_text "Stack your real chores (2 chosen)"
    assert_field "battle-title", with: "The Kitchen boss"
  end

  test "a blitz keeps going when you leave and come back, and you choose the chores" do
    user = users(:one)
    user.tasks.destroy_all
    %w[Alpha Bravo Charlie].each { |t| user.tasks.create!(title: "Chore #{t}", duration_minutes: 3) }
    visit blitz_path
    assert_text "Choose your chores"
    js_click find_button("Clear")
    js_click find_field("Chore Bravo", visible: :all)
    assert_text "1 chore"
    js_click find_button("Start the blitz")
    assert_selector "[role=timer]"
    assert_text "Chore Bravo"
    assert_no_text "Chore Alpha"

    visit root_path
    assert_link "Blitz:", wait: 8
    click_link "Blitz:"
    assert_text "Your line-up"
    assert_text "Chore Bravo"
    assert_text "Add more chores (2 ready)"
  end

  test "add a real reward from the ideas and spend coins on it" do
    user = users(:one)
    user.progress.update!(coins: 100)
    visit rewards_path
    assert_text "Your rewards"
    js_click find_button("Add idea: A sweet treat, 30 coins", visible: :all)
    assert_text "A sweet treat"
    js_click find_button("Treat yourself")
    within("[role=dialog]") do
      assert_text "Spend 30 coins"
      js_click find_button("Yes, spend them")
    end
    assert_text "Enjoy: A sweet treat"
    assert_text "Rewards enjoyed"
    assert_equal 70, user.progress.reload.coins
  end

  test "the codex, insights, badges and challenges all load" do
    visit codex_path
    assert_text "Monster Codex"
    assert_text "Undiscovered monster", count: 8

    visit insights_path
    assert_text "A blank page"

    visit achievements_path
    assert_text "Next to earn"

    visit root_path
    assert_selector "section[aria-label='Challenges']"
    assert_text "Optional extras"
  end

  test "the sanctuary shows locked rooms and the living room" do
    visit sanctuary_path
    assert_selector "button[aria-pressed='true']", text: "Living room"
    assert_selector "button[disabled]", text: "Kitchen"
    assert_text "level 3"
  end
end
