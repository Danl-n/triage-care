# Cierre de una atención en curso (POST /atenciones/:atencion_id/cierre).
class CierresController < ApplicationController
  requiere_permiso "atenciones:cerrar"

  def create
    atencion = Atencion.find(params.expect(:atencion_id))

    if atencion.en_atencion?
      atencion.cerrar!
      redirect_to atencion_plan_path(atencion), notice: "Atención finalizada: recursos liberados e insumos descontados.",
                                                status: :see_other
    else
      redirect_to atencion, alert: "Solo se cierra una atención en atención.", status: :see_other
    end
  end
end
