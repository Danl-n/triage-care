module Triage
  module ReglasSalida
    # Primer eslabón: recomendar derivación si falta un recurso requerido, faltan insumos o el
    # inicio estimado supera el límite de derivación del nivel de riesgo.
    class Derivar < Regla
      SALIDA = "derivar"

      private
        def aplica?(contexto)
          motivos(contexto).any?
        end

        def razon(contexto)
          motivos(contexto).join(". ")
        end

        def motivos(contexto)
          motivos = contexto.recursos_faltantes.map { |recurso| "No hay #{recurso}" }
          if contexto.insumos_faltantes.any?
            motivos << "Faltan insumos: #{contexto.insumos_faltantes.map { |requerido| requerido.insumo.nombre }.join(', ')}"
          end
          if contexto.excede_limite?
            motivos << "El inicio estimado (en #{contexto.minutos_hasta_inicio} min) supera el límite " \
                       "de derivación del nivel (#{contexto.limite_derivacion_minutos} min)"
          end
          motivos
        end
    end
  end
end
