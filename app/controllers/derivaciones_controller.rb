# Derivación de una atención en espera a un hospital de referencia (/atenciones/:atencion_id/derivacion).
# Se guarda como un PlanAtencion con salida "derivar". Dropdown dependiente Tipo de red → Hospital.
class DerivacionesController < ApplicationController
  requiere_permiso "atenciones:derivar"
  before_action :set_atencion
  before_action :exigir_en_espera

  def new
    plan = Triage::ColaPlanificada.new(reloj: Configuracion.actual.reloj).plan_de(@atencion)
    # Si el sistema recomienda derivar, su razón se propone como motivo (el médico puede cambiarla).
    @derivacion = @atencion.build_plan_atencion(motivo_derivacion: (plan.razon if plan&.derivar?))
  end

  def create
    @derivacion = @atencion.build_plan_atencion(derivacion_params.merge(salida: "derivar", confirmado_por: Current.user))

    if @atencion.derivar(@derivacion)
      redirect_to atencion_plan_path(@atencion), notice: "Atención derivada correctamente.", status: :see_other
    else
      render :new, status: :unprocessable_content
    end
  end

  private
    def set_atencion
      @atencion = Atencion.find(params.expect(:atencion_id))
    end

    def exigir_en_espera
      return if @atencion.en_espera?

      redirect_to @atencion, alert: "Solo se deriva una atención en espera.", status: :see_other
    end

    # tipo_red_id no se guarda: viaja para que el modelo verifique que el hospital pertenece a esa red.
    def derivacion_params
      params.expect(plan_atencion: [ :tipo_red_id, :hospital_destino_id, :motivo_derivacion ])
    end
end
