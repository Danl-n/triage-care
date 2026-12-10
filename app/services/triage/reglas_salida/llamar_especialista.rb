module Triage
  module ReglasSalida
    class LlamarEspecialista < Regla
      SALIDA = "llamar"

      private
        def aplica?(contexto)
          contexto.especialista.de_llamada?
        end

        def razon(contexto)
          especialista = contexto.especialista
          "#{especialista.recurso.nombre_completo} está de llamada: disponible en " \
            "#{contexto.minutos_hasta(especialista.disponible_desde)} min"
        end
    end
  end
end
