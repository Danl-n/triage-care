module Triage
  module ReglasSalida
    # Eslabón base de la cadena. Cada subclase define SALIDA, aplica?(contexto) y razon(contexto).
    class Regla
      def initialize(siguiente = nil)
        @siguiente = siguiente
      end

      def resolver(contexto)
        return Decision.new(salida: self.class::SALIDA, razon: razon(contexto)) if aplica?(contexto)

        @siguiente.resolver(contexto)
      end
    end
  end
end
