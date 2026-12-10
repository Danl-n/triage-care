require "test_helper"

# Pruebas de la matriz de permisos (db/seeds/roles_permisos.yml) en los controladores principales.
# El patrón de cada caso: iniciar sesión con un rol, intentar la acción y comprobar el resultado.
class AutorizacionTest < ActionDispatch::IntegrationTest
  def datos_paciente
    { cedula: "0918765439", nombres: "Ana María", apellidos: "Torres León", fecha_nacimiento: "1992-07-02",
      sexo: "femenino", provincia_id: provincias(:guayas).id, canton_id: cantones(:guayaquil).id }
  end

  def assert_denegado
    assert_redirected_to root_path
    assert_equal Autorizacion::MENSAJE_SIN_PERMISO, flash[:alert]
  end

  test "todos los roles pueden consultar los catálogos, la cola y el panel" do
    %i[ admin enfermero medico ].each do |usuario|
      sign_in_as users(usuario)

      [ provincias_path, pacientes_path, motivos_consulta_path, cola_path, root_path ].each do |ruta|
        get ruta
        assert_response :success, "#{usuario} debería poder abrir #{ruta}"
      end
    end
  end

  test "solo el administrador gestiona catálogos" do
    sign_in_as users(:enfermero)
    assert_no_difference("Provincia.count") do
      post provincias_path, params: { provincia: { codigo: "30", nombre: "Exterior" } }
    end
    assert_denegado

    sign_in_as users(:admin)
    get new_provincia_path
    assert_response :success
  end

  test "el enfermero crea pacientes; el administrador y el médico no" do
    %i[ admin medico ].each do |usuario|
      sign_in_as users(usuario)
      assert_no_difference("Paciente.count") { post pacientes_path, params: { paciente: datos_paciente } }
      assert_denegado
    end

    sign_in_as users(:enfermero)
    assert_difference("Paciente.count") { post pacientes_path, params: { paciente: datos_paciente } }
  end

  test "en JSON, una acción sin permiso responde 403" do
    sign_in_as users(:medico)

    post pacientes_path, params: { paciente: datos_paciente }, as: :json

    assert_response :forbidden
    assert_equal Autorizacion::MENSAJE_SIN_PERMISO, response.parsed_body["error"]
  end

  test "motivos de consulta: solo quien tiene el permiso especial los gestiona" do
    sign_in_as users(:medico)
    get new_motivo_consulta_path
    assert_denegado

    sign_in_as users(:coordinador)
    get new_motivo_consulta_path
    assert_response :success
  end

  test "tomas: las registran el enfermero y el médico, no el administrador" do
    atencion = atenciones(:valentina_en_espera)

    sign_in_as users(:admin)
    get new_atencion_toma_path(atencion)
    assert_denegado

    %i[ enfermero medico ].each do |usuario|
      sign_in_as users(usuario)
      get new_atencion_toma_path(atencion)
      assert_response :success
    end
  end

  test "atenciones: solo el enfermero las registra" do
    sign_in_as users(:medico)
    get new_atencion_path
    assert_denegado

    sign_in_as users(:enfermero)
    get new_atencion_path
    assert_response :success
  end

  test "niveles de riesgo: solo el administrador edita los tiempos" do
    sign_in_as users(:enfermero)
    patch nivel_riesgo_path(niveles_riesgo(:alto)), params: { nivel_riesgo: { espera_maxima_minutos: 9 } }
    assert_denegado
    assert_equal 0, niveles_riesgo(:alto).reload.espera_maxima_minutos
  end

  test "usuarios y roles: solo el administrador" do
    sign_in_as users(:enfermero)
    get users_path
    assert_denegado
    get roles_path
    assert_denegado

    sign_in_as users(:admin)
    get users_path
    assert_response :success
  end

  test "las vistas ocultan los botones de acciones sin permiso" do
    sign_in_as users(:enfermero)
    get provincias_path
    assert_select "a[href=?]", new_provincia_path, count: 0
    assert_select "a[href=?]", users_path, count: 0

    sign_in_as users(:admin)
    get provincias_path
    assert_select "a[href=?]", new_provincia_path
    assert_select "a[href=?]", users_path
  end
end
