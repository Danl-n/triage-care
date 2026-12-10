class User < ApplicationRecord
  has_secure_password
  belongs_to :rol
  has_many :sessions, dependent: :destroy
  has_many :usuario_permisos, dependent: :destroy
  has_many :permisos_especiales, through: :usuario_permisos, source: :permiso
  has_many :tomas_registradas, class_name: "Toma", foreign_key: :registrada_por_id,
                               inverse_of: :registrada_por, dependent: :restrict_with_error
  has_one :medico, foreign_key: :usuario_id, inverse_of: :usuario, dependent: :nullify
  has_many :planes_confirmados, class_name: "PlanAtencion", foreign_key: :confirmado_por_id,
                                inverse_of: :confirmado_por, dependent: :restrict_with_error

  normalizes :email_address, with: ->(e) { e.strip.downcase }

  validates :email_address, presence: true, uniqueness: true,
                            format: { with: URI::MailTo::EMAIL_REGEXP, allow_blank: true }

  # ¿Puede el usuario hacer esta acción? Tiene el permiso si lo da su rol o si se le asignó
  # como permiso especial. Ejemplo: usuario.puede?("pacientes:crear")
  def puede?(codigo)
    codigos_permisos.include?(codigo)
  end

  # Se calcula una sola vez por objeto (memoización): en una petición se consulta muchas veces.
  def codigos_permisos
    @codigos_permisos ||= (rol.permisos.pluck(:codigo) + permisos_especiales.pluck(:codigo)).to_set
  end
end
