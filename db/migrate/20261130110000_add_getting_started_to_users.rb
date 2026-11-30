class AddGettingStartedToUsers < ActiveRecord::Migration[8.0]
  def change
    add_column :users, :help_progress, :jsonb, null: false, default: {}
    add_column :users, :getting_started_hidden_at, :datetime
  end
end
