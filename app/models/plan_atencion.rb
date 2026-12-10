# Plan de atención CONFIRMADO por un médico, o una derivación. Los planes tentativos
# no se guardan: los calcula Triage::AsignadorRecursos cada vez que se consultan.
class PlanAtencion < ApplicationRecord
  belongs_to :atencion
  belongs_to :especialista, class_name: "Medico", optional: true
  belongs_to :anestesista, class_name: "Medico", optional: true
  belongs_to :quirofano, optional: true
  belongs_to :confirmado_por, class_name: "User"
  belongs_to :hospital_destino, class_name: "HospitalReferencia", optional: true
  has_many :reservas_insumo, dependent: :destroy

  enum :salida, { atender: "atender", esperar: "esperar", llamar: "llamar", derivar: "derivar" }, validate: true

  # Atributo virtual para el dropdown dependiente Tipo de red → Hospital (no se guarda).
  attribute :tipo_red_id, :integer

  validates :atencion_id, uniqueness: true

  with_options if: :derivar? do
    validates :hospital_destino, :motivo_derivacion, presence: true
  end

  with_options unless: :derivar? do
    validates :especialista, :inicio_estimado, :fin_estimado, presence: true
  end

  validate :fin_posterior_al_inicio
  validate :hospital_pertenece_al_tipo_red

  # Planes de las atenciones que se están atendiendo: de ellos se deduce qué está ocupado.
  scope :en_curso, -> { joins(:atencion).merge(Atencion.en_atencion) }

  def tipo_red_id
    super || hospital_destino&.tipo_red_id
  end

  private
    def fin_posterior_al_inicio
      return if inicio_estimado.blank? || fin_estimado.blank?

      errors.add(:fin_estimado, :posterior_al_inicio) if fin_estimado <= inicio_estimado
    end

    def hospital_pertenece_al_tipo_red
      return if hospital_destino.blank? || self[:tipo_red_id].blank?

      errors.add(:hospital_destino, :no_pertenece_a_tipo_red) if hospital_destino.tipo_red_id != self[:tipo_red_id]
    end
end
