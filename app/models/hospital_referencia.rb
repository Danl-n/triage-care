class HospitalReferencia < ApplicationRecord
  belongs_to :tipo_red
  has_many :derivaciones, class_name: "PlanAtencion", foreign_key: :hospital_destino_id,
                          inverse_of: :hospital_destino, dependent: :restrict_with_error

  normalizes :nombre, with: ->(nombre) { nombre.strip }

  validates :nombre, presence: true, uniqueness: { case_sensitive: false }
  validates :telefono, format: { with: /\A[0-9 +()-]{7,20}\z/, allow_blank: true }
end
