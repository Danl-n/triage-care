module Triage
  # Estrategia para un médico de llamada. Si no está ocupado, hay que llamarlo: llega dentro de
  # su tiempo de llegada. Si está ocupado, ya está en el hospital: queda libre al terminar.
  class DisponibilidadDeLlamada
    def disponible_desde(turno, ahora:, ocupado_hasta:)
      return [ ahora, ocupado_hasta ].max if ocupado_hasta

      ahora + turno.tiempo_llegada_minutos.minutes
    end
  end
end
