require "test_helper"

class DashboardControllerTest < ActionDispatch::IntegrationTest
  test "redirige al login si no hay sesión" do
    get root_path

    assert_redirected_to new_session_path
  end

  test "muestra los pacientes por nivel, las esperas excedidas y las derivaciones recomendadas" do
    sign_in_as users(:medico)

    get root_path

    assert_response :success
    # Valentina (fixture): Bajo-medio, espera máxima vencida hace 10 min y sin médico de
    # Emergencias de turno ahora → derivación recomendada.
    assert_select ".indicador--bajo-medio .indicador__valor", "1"
    assert_select ".indicador--alto .indicador__valor", "0"
    assert_match "Esperas excedidas (1)", response.body
    assert_match "Derivaciones recomendadas (1)", response.body
    assert_match "No hay especialista de Medicina de Emergencias en turno", response.body
  end

  test "lista las atenciones en curso con su especialista" do
    atencion = atenciones(:valentina_en_espera)
    PlanAtencion.create!(atencion: atencion, salida: "atender", especialista: medicos(:paredes),
                         inicio_estimado: Time.current, fin_estimado: 30.minutes.from_now, confirmado_por: users(:medico))
    atencion.update!(estado: "en_atencion")
    sign_in_as users(:enfermero)

    get root_path

    assert_match "Atenciones en curso (1)", response.body
    assert_match "Paredes Andrea", response.body
  end

  test "el pie muestra la hora del sistema e indica si es simulada" do
    Configuracion.actual.update!(hora_simulada: Time.zone.parse("2026-12-10 14:00"))
    sign_in_as users(:admin)

    get root_path

    assert_select ".layout__pie", /10\/12\/2026 14:00 \(simulada\)/
  end
end
