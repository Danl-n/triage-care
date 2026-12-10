module Triage
  # Factory: el único lugar que sabe qué estrategia corresponde a cada modalidad de turno.
  # Una modalidad nueva es una clase nueva y una línea aquí (abierto/cerrado).
  class FabricaDisponibilidad
    ESTRATEGIAS = {
      "presencial" => DisponibilidadPresencial,
      "de_llamada" => DisponibilidadDeLlamada
    }.freeze

    def self.para(modalidad)
      ESTRATEGIAS.fetch(modalidad) { raise ArgumentError, "Modalidad de turno desconocida: #{modalidad}" }.new
    end
  end
end
