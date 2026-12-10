require "test_helper"

class ConfiguracionesControllerTest < ActionDispatch::IntegrationTest
  test "el administrador activa y desactiva la hora simulada" do
    sign_in_as users(:admin)

    patch configuracion_path, params: { configuracion: { hora_simulada: "2026-12-10T14:00" } }
    assert_redirected_to niveles_riesgo_path
    assert_equal Time.zone.parse("2026-12-10 14:00"), Configuracion.actual.hora_simulada

    get niveles_riesgo_path
    assert_match "Simulada:", response.body

    patch configuracion_path, params: { configuracion: { hora_simulada: "" } }
    assert_not Configuracion.actual.hora_simulada?
  end

  test "los demás roles no pueden cambiar la hora" do
    sign_in_as users(:medico)

    patch configuracion_path, params: { configuracion: { hora_simulada: "2026-12-10T14:00" } }

    assert_redirected_to root_path
    assert_not Configuracion.actual.hora_simulada?
  end
end
