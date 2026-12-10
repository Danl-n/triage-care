# Configuración del sistema: una sola fila. hora_simulada en NULL significa "usar la hora real".
class CreateConfiguraciones < ActiveRecord::Migration[8.1]
  def change
    create_table :configuraciones do |t|
      t.datetime :hora_simulada

      t.timestamps
    end
    # Índice único sobre una expresión constante: PostgreSQL no permite una segunda fila.
    add_index :configuraciones, "(true)", unique: true, name: "index_configuraciones_fila_unica"
  end
end
