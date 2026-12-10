# Permisos especiales: se suman a los del rol de un usuario concreto
# (por ejemplo, "motivos_consulta:gestionar" para el médico coordinador).
class CreateUsuarioPermisos < ActiveRecord::Migration[8.1]
  def change
    create_table :usuario_permisos do |t|
      t.references :user, null: false, foreign_key: true
      t.references :permiso, null: false, foreign_key: true

      t.timestamps
    end
    add_index :usuario_permisos, %i[ user_id permiso_id ], unique: true
  end
end
