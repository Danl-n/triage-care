class Medico < ApplicationRecord
  belongs_to :especialidad
  # Cuenta de usuario del médico (opcional): permite saber qué médico confirma un plan.
  belongs_to :usuario, class_name: "User", optional: true, inverse_of: :medico
  has_many :turnos, dependent: :restrict_with_error
  has_many :planes_como_especialista, class_name: "PlanAtencion", foreign_key: :especialista_id,
                                      inverse_of: :especialista, dependent: :restrict_with_error
  has_many :planes_como_anestesista, class_name: "PlanAtencion", foreign_key: :anestesista_id,
                                     inverse_of: :anestesista, dependent: :restrict_with_error

  normalizes :nombres, :apellidos, with: ->(texto) { texto.strip }
  normalizes :cedula, with: ->(cedula) { cedula.strip }

  validates :cedula, presence: true, uniqueness: true, cedula_ecuatoriana: { allow_blank: true }
  validates :nombres, :apellidos, presence: true
  validates :usuario_id, uniqueness: { allow_nil: true }

  scope :de_especialidad, ->(especialidad_id) { where(especialidad_id: especialidad_id).order(:apellidos, :nombres) }

  def nombre_completo
    "#{apellidos} #{nombres}"
  end
end
