class CreateRolPermisos < ActiveRecord::Migration[8.1]
  def change
    create_table :rol_permisos do |t|
      t.references :rol, null: false, foreign_key: { to_table: :roles }
      t.references :permiso, null: false, foreign_key: true

      t.timestamps
    end
    add_index :rol_permisos, %i[ rol_id permiso_id ], unique: true
  end
end
