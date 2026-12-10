class CreatePermisos < ActiveRecord::Migration[8.1]
  def change
    create_table :permisos do |t|
      # Formato "recurso:accion", por ejemplo "pacientes:crear".
      t.string :codigo, null: false
      t.string :descripcion, null: false

      t.timestamps
    end
    add_index :permisos, :codigo, unique: true
    add_check_constraint :permisos, "codigo ~ '^[a-z_]+:[a-z_]+$'", name: "permisos_codigo_recurso_accion"
  end
end
