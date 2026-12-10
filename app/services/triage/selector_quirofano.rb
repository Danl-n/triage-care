module Triage
  # Elige el quirófano que se libera primero. Los que están en mantenimiento se descartan;
  # el estado manual "ocupado" no se usa: la ocupación se deduce de los planes en curso.
  class SelectorQuirofano
    def initialize(ahora:)
      @ahora = ahora
    end

    # Devuelve una Asignacion, o nil si no hay ningún quirófano operativo.
    def elegir(quirofanos, estado)
      quirofanos.reject(&:mantenimiento?)
                .map { |quirofano| asignacion_para(quirofano, estado) }
                .min_by(&:disponible_desde)
    end

    private
      def asignacion_para(quirofano, estado)
        desde = [ @ahora, estado.quirofano_ocupado_hasta(quirofano) ].compact.max
        Asignacion.new(recurso: quirofano, disponible_desde: desde, modalidad: nil)
      end
  end
end
