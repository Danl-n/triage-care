module Triage
  # Fachada (Facade) de las dos etapas del core: la usan la cola, el dashboard y la pantalla del plan.
  #   1. Atenciones en espera: las que no tienen toma van aparte (sin nivel no se pueden ordenar).
  #   2. Etapa 1: ordena la cola con el PriorizadorCola.
  #   3. Etapa 2: carga los recursos de la base y asigna un plan tentativo a cada atención, en orden.
  # Cada método calcula una sola vez (memoización) y solo cuando se le pide.
  class ColaPlanificada
    def initialize(reloj:)
      @reloj = reloj
    end

    def ahora
      @ahora ||= @reloj.ahora
    end

    def priorizador
      @priorizador ||= PriorizadorCola.new(ahora: ahora)
    end

    def sin_valorar
      separar.first
    end

    def cola
      @cola ||= priorizador.ordenar(separar.last)
    end

    def planes
      @planes ||= AsignadorRecursos.new(reloj: @reloj)
                                   .asignar(cola, CargadorEstadoRecursos.new(ahora: ahora).cargar)
                                   .index_by { |plan| plan.atencion.id }
    end

    # Plan tentativo de una atención (nil si no está en la cola de valoradas).
    def plan_de(atencion)
      planes[atencion.id]
    end

    private
      def separar
        @separar ||= Atencion.en_espera
                             .includes(:paciente, ultima_toma: :nivel_riesgo,
                                                  motivo_consulta: [ :especialidad, { insumos_requeridos: :insumo } ])
                             .order(:hora_llegada)
                             .partition { |atencion| atencion.ultima_toma.nil? }
      end
  end
end
