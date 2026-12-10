# Autorización por permisos (usuario → rol → permisos, más los permisos especiales del usuario).
#
# Uso en un controlador:
#   requiere_permiso "pacientes:crear", only: %i[ new create ]
#
# Si el usuario no tiene el permiso, la acción no se ejecuta: en HTML se redirige con un mensaje
# y en JSON se responde 403 Forbidden. Las vistas usan puede? solo para OCULTAR botones;
# la seguridad real está aquí, en el back-end.
module Autorizacion
  extend ActiveSupport::Concern

  MENSAJE_SIN_PERMISO = "No tienes permiso para realizar esta acción.".freeze

  included do
    helper_method :puede?
  end

  class_methods do
    def requiere_permiso(codigo, **opciones)
      before_action(**opciones) { exigir_permiso(codigo) }
    end
  end

  private
    def puede?(codigo)
      Current.user&.puede?(codigo) || false
    end

    def exigir_permiso(codigo)
      return if puede?(codigo)

      respond_to do |format|
        format.html { redirect_back_or_to root_path, alert: MENSAJE_SIN_PERMISO, status: :see_other }
        format.json { render json: { error: MENSAJE_SIN_PERMISO }, status: :forbidden }
      end
    end
end
