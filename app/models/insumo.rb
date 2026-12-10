class Insumo < ApplicationRecord
  has_many :insumos_requeridos, dependent: :restrict_with_error
  has_many :reservas_insumo, dependent: :restrict_with_error

  normalizes :nombre, :unidad, with: ->(texto) { texto.strip }

  validates :nombre, presence: true, uniqueness: { case_sensitive: false }
  validates :unidad, presence: true
  validates :stock_disponible, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :stock_reservado, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validate :reservado_no_supera_disponible

  # Unidades que todavía se pueden reservar.
  def stock_libre
    stock_disponible - stock_reservado
  end

  private
    def reservado_no_supera_disponible
      return if stock_disponible.blank? || stock_reservado.blank?

      errors.add(:stock_disponible, :menor_que_reservado, reservado: stock_reservado) if stock_reservado > stock_disponible
    end
end
