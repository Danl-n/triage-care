module Triage
  # Estrategia para un médico de llamada. Si no está ocupado, no está en el hospital: hay que
  # convocarlo y llega dentro de su tiempo de llegada. Si está ocupado, ya vino por otro plan:
  # queda libre al terminar y no hay que volver a llamarlo.
  class DisponibilidadDeLlamada
    def disponible_desde(turno, ahora:, ocupado_hasta:)
      return ahora + turno.tiempo_llegada_minutos.minutes if por_convocar?(ocupado_hasta: ocupado_hasta)

      [ ahora, ocupado_hasta ].max
    end

    def por_convocar?(ocupado_hasta:)
      ocupado_hasta.nil?
    end
  end
end
