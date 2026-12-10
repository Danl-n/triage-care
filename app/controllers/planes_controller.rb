# Plan de atención de una atención (recurso singular anidado: /atenciones/:atencion_id/plan).
#   show:   el plan confirmado o la derivación, si ya existe; si no, el plan tentativo calculado al vuelo.
#   create: confirmar el plan tentativo (solo con el permiso "planes:confirmar").
class PlanesController < ApplicationController
  requiere_permiso "planes:confirmar", only: %i[ create ]
  before_action :set_atencion

  def show
    @plan_guardado = @atencion.plan_atencion
    @cola = Triage::ColaPlanificada.new(reloj: Configuracion.actual.reloj)
    @plan = @cola.plan_de(@atencion) if @plan_guardado.nil?
  end

  def create
    plan = Triage::ColaPlanificada.new(reloj: Configuracion.actual.reloj).plan_de(@atencion)

    if plan.nil?
      redirect_to atencion_plan_path(@atencion), alert: "La atención no está en la cola de espera valorada.", status: :see_other
    elsif plan.derivar?
      redirect_to atencion_plan_path(@atencion), alert: "El plan recomienda derivar: use la opción Derivar.", status: :see_other
    else
      @atencion.confirmar_plan!(plan, confirmado_por: Current.user)
      redirect_to atencion_plan_path(@atencion), notice: "Plan confirmado: la atención está en curso.", status: :see_other
    end
  rescue ActiveRecord::CheckViolation
    redirect_to atencion_plan_path(@atencion), alert: "El stock cambió mientras se confirmaba el plan. Inténtelo de nuevo.",
                                               status: :see_other
  end

  private
    def set_atencion
      @atencion = Atencion.find(params.expect(:atencion_id))
    end
end
