class Permiso < ApplicationRecord
  FORMATO_CODIGO = /\A[a-z_]+:[a-z_]+\z/

  has_many :rol_permisos, dependent: :restrict_with_error
  has_many :usuario_permisos, dependent: :restrict_with_error

  validates :codigo, presence: true, uniqueness: true, format: { with: FORMATO_CODIGO, allow_blank: true }
  validates :descripcion, presence: true

  scope :ordenados, -> { order(:codigo) }
end
