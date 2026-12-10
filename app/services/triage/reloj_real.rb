module Triage
  # Reloj del sistema en producción: la hora real.
  # Tiene la misma interfaz que RelojSimulado (#ahora), así que quien lo usa no sabe cuál recibe:
  # depende de la abstracción "algo que responde a ahora", no de Time.current (inversión de dependencias).
  class RelojReal
    def ahora
      Time.current
    end
  end
end
