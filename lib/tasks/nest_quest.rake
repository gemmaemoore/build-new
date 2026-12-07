namespace :nest_quest do
  desc "Make one real Claude call with a sample household and report whether the plan validates (needs ANTHROPIC_API_KEY)"
  task check_planner: :environment do
    unless Quests::ClaudeClient.configured?
      puts "ANTHROPIC_API_KEY is not set. Run:  ANTHROPIC_API_KEY=sk-... bin/rails nest_quest:check_planner"
      exit 1
    end

    puts "Calling #{Quests::ClaudeClient::MODEL} ..."
    result = Quests::PlannerCheck.call(client: Quests::ClaudeClient.new)

    if result.ok
      plan = result.plan
      puts "OK: the response parsed and passed every validation rule (source: #{plan.source})."
      puts "Plan: #{plan.title} (#{plan.total_minutes} of #{plan.minutes} minutes)"
      plan.quests.each { |q| puts "  - #{q[:quest_title]}: #{q[:real_task]} (#{q[:estimated_minutes]} min)" }
      puts "Nothing was saved; the sample household was rolled back."
    else
      puts "FAILED: #{result.error}"
      puts "The app would fall back to the rules-based plan in this case."
      exit 1
    end
  end

  desc "Print a new VAPID key pair for browser push notifications"
  task vapid_keys: :environment do
    keys = WebPush.generate_key
    puts "Set these in the environment (never commit the private key):"
    puts "  VAPID_PUBLIC_KEY=#{keys.public_key}"
    puts "  VAPID_PRIVATE_KEY=#{keys.private_key}"
    puts "  VAPID_SUBJECT=mailto:you@example.com   # optional contact"
  end

  desc "Create a realistic demo household (development only) and print its login. Used by script/demo/capture.rb"
  task demo_user: :environment do
    abort "Demo data is for development only." unless Rails.env.development?

    email = "demo#{Time.now.to_i}@example.com"
    user = User.create!(email: email, password: "demopass123", display_name: "Gemma", timezone: "Europe/London")
    draft = Onboarding::Draft.new(user)
    draft.rooms = { "kitchen" => 1, "bathroom" => 1, "bedroom" => 2, "living_room" => 1, "kids_room" => 1 }
    draft.chores = draft.default_chores + %w[kitchen.oven kitchen.fridge bathroom.shower living_room.dust]
    draft.save!
    Onboarding::Complete.call(user: user, draft: draft, display_name: "Gemma", anchor: "after dinner", treat: "a podcast")

    jasmine = user.household_members.create!(name: "Jasmine", coins: 25)
    oscar = user.household_members.create!(name: "Oscar", coins: 60)
    layla = user.household_members.create!(name: "Layla", coins: 40)
    kids = [ jasmine, oscar, layla ]
    user.tasks.where(room: "kids_room").order(:id).each_with_index { |t, i| t.update!(assignee: kids[i % kids.size]) }
    user.progress.update!(xp: 130, coins: 140)
    [ [ "A sweet treat", 30, nil, nil ], [ "Pamper evening", 150, nil, nil ], [ "Pocket money", 50, "£1", oscar ],
      [ "Movie night", 100, nil, jasmine ], [ "Stay up 30 minutes later", 40, nil, layla ] ].each do |title, cost, note, member|
      user.rewards.create!(title: title, cost: cost, note: note, member: member)
    end
    %w[table_lamp meadow_frame woven_rug].each do |key|
      user.owned_decorations.find_or_create_by!(decoration_key: key)
      Sanctuary::Equip.call(user: user, key: key)
    end

    puts "EMAIL=#{email}"
    puts "PASSWORD=demopass123"
  end
end
