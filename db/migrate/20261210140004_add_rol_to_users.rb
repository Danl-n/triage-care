# Todo usuario pertenece a un rol. Los usuarios que ya existían (el administrador de los seeds)
# reciben el rol Administrador antes de volver la columna NOT NULL; si no, la migración fallaría.
class AddRolToUsers < ActiveRecord::Migration[8.1]
  def up
    add_reference :users, :rol, foreign_key: { to_table: :roles }

    execute <<~SQL
      INSERT INTO roles (nombre, descripcion, created_at, updated_at)
      SELECT 'Administrador', 'Gestiona usuarios, catálogos, recursos y configuración', NOW(), NOW()
      WHERE EXISTS (SELECT 1 FROM users)
      ON CONFLICT (nombre) DO NOTHING;

      UPDATE users SET rol_id = (SELECT id FROM roles WHERE nombre = 'Administrador') WHERE rol_id IS NULL;
    SQL

    change_column_null :users, :rol_id, false
  end

  def down
    remove_reference :users, :rol, foreign_key: { to_table: :roles }
  end
end
