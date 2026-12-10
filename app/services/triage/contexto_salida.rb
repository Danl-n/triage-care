module Triage
  # Lo que necesitan las reglas de salida para decidir. inicio es nil si falta algún recurso.
  ContextoSalida = Data.define(:ahora, :especialista, :recursos_faltantes, :insumos_faltantes,
                               :inicio, :limite_derivacion_minutos) do
    def minutos_hasta(hora)
      ((hora - ahora) / 60).ceil
    end

    def minutos_hasta_inicio
      minutos_hasta(inicio)
    end

    def excede_limite?
      inicio.present? && minutos_hasta_inicio > limite_derivacion_minutos
    end
  end
end
