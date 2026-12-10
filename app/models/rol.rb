class Rol < ApplicationRecord
  has_many :rol_permisos, dependent: :destroy
  has_many :permisos, through: :rol_permisos
  has_many :users, dependent: :restrict_with_error

  normalizes :nombre, with: ->(nombre) { nombre.strip }

  validates :nombre, presence: true, uniqueness: { case_sensitive: false }

  scope :alfabeticos, -> { order(:nombre) }
end
