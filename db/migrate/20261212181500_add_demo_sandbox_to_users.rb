class AddDemoSandboxToUsers < ActiveRecord::Migration[7.2]
  def change
    add_column :users, :demo_sandbox, :boolean, default: false, null: false
    add_column :users, :demo_expires_at, :datetime
    add_index :users, :demo_sandbox
    add_index :users, :demo_expires_at
  end
end
