# frozen_string_literal: true

# The Help screen and the on/off switch for the getting-started guide.
class HelpController < ApplicationController
  def show
    steps = Habits::GettingStarted.new(Current.user).steps
    render inertia: "Help", props: {
      steps: steps.map(&:to_h),
      guide_hidden: Current.user.getting_started_hidden_at.present?
    }
  end

  def hide
    Current.user.update!(getting_started_hidden_at: Time.current)
    redirect_back fallback_location: root_path
  end

  def restore
    Current.user.update!(getting_started_hidden_at: nil)
    redirect_back fallback_location: help_path
  end
end
