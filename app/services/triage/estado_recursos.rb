module Triage
  # Foto en memoria de los recursos en un momento: turnos vigentes, quirófanos, hasta cuándo está
  # ocupado cada médico y cada quirófano, y el stock libre de cada insumo.
  #
  # El asignador la MODIFICA con reservar(plan): así el siguiente paciente de la cola ve ocupados
  # los recursos del anterior. Es una copia creada para un solo cálculo, nunca se guarda en la base.
  class EstadoRecursos
    attr_reader :turnos, :quirofanos

    def initialize(turnos:, quirofanos:, stock_libre:, especialidad_anestesia_id:,
                   medicos_ocupados: {}, quirofanos_ocupados: {})
      @turnos = turnos
      @quirofanos = quirofanos
      @stock_libre = stock_libre.dup
      @especialidad_anestesia_id = especialidad_anestesia_id
      @medicos_ocupados = medicos_ocupados.dup
      @quirofanos_ocupados = quirofanos_ocupados.dup
    end

    def turnos_de_especialidad(especialidad_id)
      turnos.select { |turno| turno.medico.especialidad_id == especialidad_id }
    end

    def turnos_de_anestesia
      turnos_de_especialidad(@especialidad_anestesia_id)
    end

    def medico_ocupado_hasta(medico)
      @medicos_ocupados[medico.id]
    end

    def quirofano_ocupado_hasta(quirofano)
      @quirofanos_ocupados[quirofano.id]
    end

    def stock_libre(insumo_id)
      @stock_libre.fetch(insumo_id, 0)
    end

    # Los insumos requeridos cuyo stock libre no alcanza (disponible − reservado < cantidad).
    def insumos_faltantes(requeridos)
      requeridos.select { |requerido| stock_libre(requerido.insumo_id) < requerido.cantidad }
    end

    # Reserva tentativa en memoria de los recursos de un plan.
    def reservar(plan)
      [ plan.especialista, plan.anestesista ].compact.each { |asignacion| ocupar(@medicos_ocupados, asignacion, plan.fin) }
      ocupar(@quirofanos_ocupados, plan.quirofano, plan.fin) if plan.quirofano
      plan.insumos_requeridos.each { |requerido| @stock_libre[requerido.insumo_id] = stock_libre(requerido.insumo_id) - requerido.cantidad }
    end

    private
      def ocupar(ocupacion, asignacion, hasta)
        ocupacion[asignacion.recurso.id] = [ ocupacion[asignacion.recurso.id], hasta ].compact.max
      end
  end
end
