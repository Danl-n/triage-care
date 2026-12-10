class ReservaInsumo < ApplicationRecord
  belongs_to :plan_atencion
  belongs_to :insumo

  validates :cantidad, numericality: { only_integer: true, greater_than: 0 }
  validates :insumo_id, uniqueness: { scope: :plan_atencion_id }
end
