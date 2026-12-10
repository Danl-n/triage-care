# Insumos apartados por un plan confirmado. Al cerrar la atención se descuentan del stock.
class CreateReservasInsumo < ActiveRecord::Migration[8.1]
  def change
    create_table :reservas_insumo do |t|
      t.references :plan_atencion, null: false, foreign_key: { to_table: :planes_atencion }
      t.references :insumo, null: false, foreign_key: true
      t.integer :cantidad, null: false

      t.timestamps
    end
    add_index :reservas_insumo, %i[ plan_atencion_id insumo_id ], unique: true
    add_check_constraint :reservas_insumo, "cantidad > 0", name: "reservas_insumo_cantidad_positiva"
  end
end
