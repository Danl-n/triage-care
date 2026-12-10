# CRUD de usuarios: solo para quien tenga "usuarios:gestionar" (el administrador).
# El modelo es User (lo creó el generador de autenticación de Rails); la URL es /usuarios.
class UsersController < ApplicationController
  requiere_permiso "usuarios:gestionar"
  before_action :set_user, only: %i[ show edit update destroy ]

  def index
    @users = User.includes(:rol, :permisos_especiales).order(:email_address)
  end

  def show
  end

  def new
    @user = User.new
  end

  def edit
  end

  def create
    @user = User.new(user_params)

    if @user.save
      redirect_to @user, notice: "Usuario creado correctamente."
    else
      render :new, status: :unprocessable_content
    end
  end

  # permiso_especial_ids= guarda los cambios de la tabla intermedia EN EL MOMENTO, antes de validar
  # el usuario. La transacción deshace esos cambios si la actualización falla.
  def update
    actualizado = User.transaction do
      @user.update(user_params) || raise(ActiveRecord::Rollback)
    end

    if actualizado
      redirect_to @user, notice: "Usuario actualizado correctamente.", status: :see_other
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    if @user == Current.user
      redirect_to @user, alert: "No puedes eliminar tu propio usuario.", status: :see_other
    elsif @user.destroy
      redirect_to users_path, notice: "Usuario eliminado correctamente.", status: :see_other
    else
      redirect_to @user, alert: @user.errors.full_messages.to_sentence, status: :see_other
    end
  end

  private
    def set_user
      @user = User.find(params.expect(:id))
    end

    # La contraseña en blanco al editar no cambia la actual (has_secure_password ignora el texto vacío).
    def user_params
      params.expect(user: [ :email_address, :password, :password_confirmation, :rol_id, permiso_especial_ids: [] ])
    end
end
