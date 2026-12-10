require "test_helper"

class UsersControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:enfermero)
    sign_in_as users(:admin)
  end

  def datos_validos(**cambios)
    { email_address: "nuevo@triagecare.ec", password: "clave-segura", password_confirmation: "clave-segura",
      rol_id: roles(:enfermero).id }.merge(cambios)
  end

  test "lista, muestra y abre los formularios" do
    get users_path
    assert_response :success

    get user_path(@user)
    assert_response :success

    get new_user_path
    assert_response :success

    get edit_user_path(@user)
    assert_response :success

    get roles_path
    assert_response :success
  end

  test "crea un usuario con su rol y permisos especiales" do
    assert_difference("User.count") do
      post users_path, params: { user: datos_validos(
        permiso_especial_ids: [ "", permisos(:motivos_consulta_gestionar).id ]) }
    end

    usuario = User.find_by!(email_address: "nuevo@triagecare.ec")
    assert_redirected_to user_path(usuario)
    assert usuario.puede?("pacientes:crear")
    assert usuario.puede?("motivos_consulta:gestionar")
  end

  test "rechaza un usuario sin rol" do
    assert_no_difference("User.count") do
      post users_path, params: { user: datos_validos(rol_id: "") }
    end

    assert_response :unprocessable_content
  end

  test "actualiza el rol sin cambiar la contraseña si se deja en blanco" do
    patch user_path(@user), params: { user: { rol_id: roles(:medico).id, password: "", password_confirmation: "" } }

    assert_redirected_to user_path(@user)
    assert_equal roles(:medico), @user.reload.rol
    assert @user.authenticate("password")
  end

  test "si la actualización falla, no se guardan los permisos especiales" do
    patch user_path(@user), params: { user: { email_address: "no-es-un-correo",
                                              permiso_especial_ids: [ permisos(:usuarios_gestionar).id ] } }

    assert_response :unprocessable_content
    assert_empty @user.reload.permisos_especiales
  end

  test "elimina un usuario sin registros asociados" do
    usuario = User.create!(datos_validos)

    assert_difference("User.count", -1) do
      delete user_path(usuario)
    end

    assert_redirected_to users_path
  end

  test "no permite eliminar el propio usuario" do
    assert_no_difference("User.count") do
      delete user_path(users(:admin))
    end

    assert_redirected_to user_path(users(:admin))
  end

  test "no elimina un usuario que registró tomas" do
    assert_no_difference("User.count") do
      delete user_path(@user)
    end

    assert_redirected_to user_path(@user)
  end
end
