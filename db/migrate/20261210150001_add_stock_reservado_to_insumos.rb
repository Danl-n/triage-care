# Unidades apartadas por planes confirmados que todavía no se cierran.
# Stock libre = stock_disponible - stock_reservado.
class AddStockReservadoToInsumos < ActiveRecord::Migration[8.1]
  def change
    add_column :insumos, :stock_reservado, :integer, default: 0, null: false
    add_check_constraint :insumos, "stock_reservado >= 0 AND stock_reservado <= stock_disponible",
                         name: "insumos_reservado_en_rango"
  end
end
