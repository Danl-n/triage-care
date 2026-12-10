# Matriz de roles y permisos, de solo lectura: se define en db/seeds/roles_permisos.yml
# porque el código depende de esos códigos. Lo que el administrador sí cambia es el rol
# y los permisos especiales de cada usuario.
class RolesController < ApplicationController
  requiere_permiso "usuarios:gestionar"

  def index
    @roles = Rol.alfabeticos.includes(:permisos)
    @permisos = Permiso.ordenados
  end
end
