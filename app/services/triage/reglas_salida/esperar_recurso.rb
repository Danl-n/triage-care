module Triage
  module ReglasSalida
    # Último eslabón: siempre aplica. Garantiza que la cadena nunca termine sin respuesta.
    class EsperarRecurso < Regla
      SALIDA = "esperar"

      private
        def aplica?(_contexto)
          true
        end

        def razon(contexto)
          "Se espera al recurso que se libera más tarde: inicio en #{contexto.minutos_hasta_inicio} min"
        end
    end
  end
end
