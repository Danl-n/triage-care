class Atencion < ApplicationRecord
  ESTADOS_ABIERTOS = %w[ en_espera en_atencion ].freeze

  belongs_to :paciente
  belongs_to :motivo_consulta
  has_many :tomas, dependent: :restrict_with_error
  has_one :ultima_toma, -> { order(tomada_en: :desc) }, class_name: "Toma"
  has_one :plan_atencion, dependent: :restrict_with_error

  enum :estado, { en_espera: "en_espera", en_atencion: "en_atencion",
                  finalizada: "finalizada", derivada: "derivada" }, validate: true

  validates :hora_llegada, presence: true
  # Solo cuando cambia: así un cambio de estado no falla si después se activa una hora simulada anterior.
  validate :hora_llegada_no_futura, if: :hora_llegada_changed?
  validate :paciente_sin_otra_atencion_abierta

  scope :abiertas, -> { where(estado: ESTADOS_ABIERTOS) }
  scope :recientes, -> { order(hora_llegada: :desc) }

  def abierta?
    estado.in?(ESTADOS_ABIERTOS)
  end

  # prioridad_riesgo y espera_maxima_hasta (junto con hora_llegada) son lo que necesita
  # Triage::PriorizadorCola. Salen de la última toma; son nil si todavía no hay tomas.
  def prioridad_riesgo
    ultima_toma&.nivel_riesgo&.prioridad
  end

  def espera_maxima_hasta
    ultima_toma&.espera_maxima_hasta
  end

  # Nivel de riesgo vigente (el de la última toma). Lo usa la etapa 2 para el límite de derivación.
  def nivel_riesgo
    ultima_toma&.nivel_riesgo
  end

  # --- Flujo del médico (etapa 2) -------------------------------------------------------------
  # Cada transición es una transacción: o se guarda todo, o no se guarda nada.

  # Guarda el plan tentativo confirmado, reserva sus insumos y pasa la atención a "en atención".
  # Desde ese momento, el especialista, el anestesista y el quirófano quedan ocupados hasta el fin estimado.
  def confirmar_plan!(plan, confirmado_por:)
    raise ArgumentError, "Solo se confirma el plan de una atención en espera" unless en_espera?
    raise ArgumentError, "Un plan que recomienda derivar no se confirma: se deriva" if plan.derivar?

    transaction do
      guardado = create_plan_atencion!(
        salida: plan.salida, especialista: plan.especialista.recurso, anestesista: plan.anestesista&.recurso,
        quirofano: plan.quirofano&.recurso, inicio_estimado: plan.inicio, fin_estimado: plan.fin,
        confirmado_por: confirmado_por
      )
      plan.insumos_requeridos.each do |requerido|
        guardado.reservas_insumo.create!(insumo_id: requerido.insumo_id, cantidad: requerido.cantidad)
        # update_counters suma en SQL (stock_reservado = stock_reservado + n): no se pierden reservas simultáneas.
        Insumo.update_counters(requerido.insumo_id, stock_reservado: requerido.cantidad)
      end
      en_atencion!
      guardado
    end
  end

  # Guarda la derivación (un PlanAtencion con salida "derivar") y pasa la atención a "derivada".
  # Devuelve false, sin cambiar nada, si la derivación no es válida (por ejemplo, sin motivo).
  def derivar(derivacion)
    transaction do
      derivacion.save && derivada!
    end
  end

  # Finaliza la atención: descuenta del stock los insumos reservados. El médico y el quirófano se
  # liberan solos, porque la ocupación se deduce de los planes de las atenciones "en atención".
  def cerrar!
    raise ArgumentError, "Solo se cierra una atención en atención" unless en_atencion?

    transaction do
      plan_atencion.reservas_insumo.each do |reserva|
        Insumo.update_counters(reserva.insumo_id, stock_disponible: -reserva.cantidad, stock_reservado: -reserva.cantidad)
      end
      finalizada!
    end
  end

  private
    def hora_llegada_no_futura
      return if hora_llegada.blank?

      errors.add(:hora_llegada, :no_futura) if hora_llegada > Configuracion.ahora
    end

    def paciente_sin_otra_atencion_abierta
      return if paciente_id.blank? || !abierta?

      otra_abierta = Atencion.abiertas.where(paciente_id: paciente_id).where.not(id: id).exists?
      errors.add(:paciente, :atencion_abierta) if otra_abierta
    end
end
