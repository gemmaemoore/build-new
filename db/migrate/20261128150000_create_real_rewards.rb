class CreateRealRewards < ActiveRecord::Migration[8.0]
  def change
    create_table :rewards do |t|
      t.references :user, null: false, foreign_key: true
      t.string :title, null: false
      t.integer :cost, null: false
      t.string :note
      t.string :category, null: false, default: "treat"
      t.references :member, foreign_key: { to_table: :household_members, on_delete: :nullify }, null: true
      t.timestamps
    end

    create_table :reward_redemptions do |t|
      t.references :user, null: false, foreign_key: true
      t.references :reward, foreign_key: { on_delete: :nullify }, null: true
      t.references :member, foreign_key: { to_table: :household_members, on_delete: :nullify }, null: true
      t.string :title, null: false
      t.string :note
      t.integer :cost, null: false
      t.datetime :redeemed_at, null: false
      t.datetime :given_at
      t.timestamps
    end
    add_index :reward_redemptions, [ :user_id, :redeemed_at ]
  end
end
