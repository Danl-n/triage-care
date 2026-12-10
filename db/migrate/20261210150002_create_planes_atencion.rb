# Solo se guardan los planes CONFIRMADOS y las derivaciones: los planes tentativos se calculan al vuelo.
class CreatePlanesAtencion < ActiveRecord::Migration[8.1]
  def change
    create_table :planes_atencion do |t|
      t.references :atencion, null: false, foreign_key: true, index: { unique: true }
      t.string :salida, null: false
      t.references :especialista, foreign_key: { to_table: :medicos }
      t.references :anestesista, foreign_key: { to_table: :medicos }
      t.references :quirofano, foreign_key: true
      t.datetime :inicio_estimado
      t.datetime :fin_estimado
      t.references :confirmado_por, null: false, foreign_key: { to_table: :users }
      t.references :hospital_destino, foreign_key: { to_table: :hospitales_referencia }
      t.text :motivo_derivacion

      t.timestamps
    end

    add_check_constraint :planes_atencion, "salida IN ('atender', 'esperar', 'llamar', 'derivar')",
                         name: "planes_atencion_salida_valida"
    # Una derivación necesita hospital y motivo; cualquier otro plan, especialista y horario.
    add_check_constraint :planes_atencion, <<~SQL.squish, name: "planes_atencion_datos_segun_salida"
      (salida = 'derivar' AND hospital_destino_id IS NOT NULL AND motivo_derivacion IS NOT NULL)
      OR (salida <> 'derivar' AND especialista_id IS NOT NULL
          AND inicio_estimado IS NOT NULL AND fin_estimado > inicio_estimado)
    SQL
  end
end
