module Triage
  # Plan propuesto para una atención. No se guarda: se calcula cada vez que se consulta la cola.
  # Cuando el médico lo confirma, sus datos pasan a un PlanAtencion (tabla planes_atencion).
  PlanTentativo = Data.define(:atencion, :salida, :razon, :especialista, :anestesista, :quirofano,
                              :inicio, :fin, :limite_derivacion_hasta, :insumos_requeridos, :insumos_faltantes) do
    def derivar?
      salida == "derivar"
    end
  end
end
