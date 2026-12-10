# Configuración del sistema (recurso singular: hay una sola). Por ahora solo la hora simulada,
# que se edita desde la pantalla de niveles de riesgo.
class ConfiguracionesController < ApplicationController
  requiere_permiso "configuracion:gestionar"

  def update
    configuracion = Configuracion.actual

    if configuracion.update(configuracion_params)
      redirect_to niveles_riesgo_path, notice: mensaje(configuracion), status: :see_other
    else
      redirect_to niveles_riesgo_path, alert: configuracion.errors.full_messages.to_sentence, status: :see_other
    end
  end

  private
    # El botón "Usar la hora real" envía hora_simulada vacía: se guarda NULL.
    def configuracion_params
      params.expect(configuracion: [ :hora_simulada ])
    end

    def mensaje(configuracion)
      if configuracion.hora_simulada?
        "Hora simulada activada: #{I18n.l(configuracion.hora_simulada, format: '%d/%m/%Y %H:%M')}."
      else
        "El sistema vuelve a usar la hora real."
      end
    end
end
