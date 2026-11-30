# frozen_string_literal: true

module Habits
  # A short, ordered "where do I start?" list. It shows one next step at a time on
  # Today (focus, not a long to-do list) and every step on the Help page. Steps
  # tick themselves off from what the person actually does.
  class GettingStarted
    Step = Struct.new(:key, :label, :detail, :href, :cta, :done, keyword_init: true)

    def self.call(user)
      new(user).call
    end

    def initialize(user)
      @user = user
    end

    def steps
      [
        Step.new(key: "first_quest", label: "Finish your first quest", cta: "Pick your one thing", href: "/",
                 detail: "Tap Start with 2 minutes, then Done. Starting counts.",
                 done: @user.completions.active.exists?),
        Step.new(key: "lucky", label: "Open today's lucky button", cta: "Open the lucky button", href: "/",
                 detail: "The bird leaves you a little something every day.",
                 done: Game::Surprise.opened_ever?(@user)),
        Step.new(key: "blitz", label: "Try a tidy blitz", cta: "Start a blitz", href: "/blitz",
                 detail: "Pick a few small chores and beat the clock for 5 minutes. Music is optional.",
                 done: progress["blitz"] == true),
        Step.new(key: "reward", label: "Choose a real reward to aim for", cta: "Pick a reward", href: "/rewards",
                 detail: "A sweet treat, a pamper evening, pocket money. Your coins buy real things.",
                 done: @user.rewards.exists?),
        Step.new(key: "stack", label: "Stack chores into a boss battle", cta: "Start a battle", href: "/battles/new",
                 detail: "Bundle a few chores for a bigger payout when you clear them all.",
                 done: @user.boss_battles.exists?),
        Step.new(key: "household", label: "Add the people you share chores with", cta: "Add people", href: "/settings",
                 detail: "Optional. Give chores to your kids and they earn coins in their own purse.",
                 done: @user.household_members.exists?)
      ]
    end

    # nil once hidden or finished: nothing to show.
    def call
      return nil if @user.getting_started_hidden_at.present?

      all = steps
      pending = all.reject(&:done)
      return nil if pending.empty?

      nxt = pending.first
      { done: all.size - pending.size, total: all.size, next: nxt.to_h.merge(position: all.index(nxt) + 1) }
    end

    private
      def progress
        @user.help_progress || {}
      end
  end
end
