module Triage
  # Estrategia para un médico presencial: ya está en el hospital, así que está disponible
  # desde ahora o, si está ocupado, desde que termina su ocupación.
  class DisponibilidadPresencial
    def disponible_desde(_turno, ahora:, ocupado_hasta:)
      [ ahora, ocupado_hasta ].compact.max
    end
  end
end
