class AddMemberPurses < ActiveRecord::Migration[8.0]
  def change
    add_column :household_members, :coins, :integer, null: false, default: 0
    add_reference :reward_transactions, :member, foreign_key: { to_table: :household_members, on_delete: :nullify }, null: true
  end
end
