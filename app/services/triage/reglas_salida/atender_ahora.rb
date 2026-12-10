module Triage
  module ReglasSalida
    class AtenderAhora < Regla
      SALIDA = "atender"

      private
        def aplica?(contexto)
          contexto.inicio <= contexto.ahora
        end

        def razon(_contexto)
          "El especialista y todos los recursos están disponibles ahora"
        end
    end
  end
end
