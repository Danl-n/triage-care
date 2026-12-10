module Triage
  # Única pieza de la etapa 2 que lee la base de datos: arma el EstadoRecursos con
  #   - los turnos vigentes a esa hora,
  #   - la ocupación deducida de los planes confirmados de las atenciones EN ATENCIÓN,
  #   - el stock libre de cada insumo (disponible − reservado).
  # Así el resto de los servicios queda en Ruby puro y se prueba sin base de datos.
  class CargadorEstadoRecursos
    ESPECIALIDAD_ANESTESIA = "Anestesiología"

    def initialize(ahora:)
      @ahora = ahora
    end

    def cargar
      planes = PlanAtencion.en_curso.to_a

      EstadoRecursos.new(
        turnos: Turno.vigentes_en(@ahora).includes(:medico).to_a,
        quirofanos: Quirofano.order(:nombre).to_a,
        stock_libre: Insumo.all.to_h { |insumo| [ insumo.id, insumo.stock_libre ] },
        especialidad_anestesia_id: Especialidad.find_by(nombre: ESPECIALIDAD_ANESTESIA)&.id,
        medicos_ocupados: ocupacion(planes) { |plan| [ plan.especialista_id, plan.anestesista_id ] },
        quirofanos_ocupados: ocupacion(planes) { |plan| [ plan.quirofano_id ] }
      )
    end

    private
      # { id del recurso => hora en que termina su última ocupación }
      def ocupacion(planes)
        planes.each_with_object({}) do |plan, ocupados|
          yield(plan).compact.each do |id|
            ocupados[id] = [ ocupados[id], plan.fin_estimado ].compact.max
          end
        end
      end
  end
end
