module Triage
  module ReglasSalida
    # Solo si hay que convocar al especialista: está de llamada y no está en el hospital.
    # Si ya vino por otro plan, no se lo vuelve a llamar: se lo espera (EsperarRecurso).
    class LlamarEspecialista < Regla
      SALIDA = "llamar"

      private
        def aplica?(contexto)
          contexto.especialista.por_convocar?
        end

        def razon(contexto)
          especialista = contexto.especialista
          "#{especialista.recurso.nombre_completo} está de llamada: llega en " \
            "#{contexto.minutos_hasta(especialista.disponible_desde)} min"
        end
    end
  end
end
