require "test_helper"

# Flujo completo de la etapa 2: plan tentativo → confirmar → cerrar, y derivación.
class FlujoMedicoTest < ActionDispatch::IntegrationTest
  include SignosDePrueba

  setup do
    # La Dra. Paredes (Medicina de Emergencias) está de turno presencial ahora.
    Turno.create!(medico: medicos(:paredes), inicio: 2.hours.ago, fin: 2.hours.from_now,
                  modalidad: "presencial", tiempo_llegada_minutos: 0)
    # José: herida cortante (Emergencias, 30 min, 2 paquetes de gasas) con NEWS2 7 → Alto.
    @jose = atencion_con_toma(pacientes(:jose), motivos_consulta(:herida), EJEMPLO_1)
    @valentina = atenciones(:valentina_en_espera) # Bajo-medio, fiebre (Emergencias, sin insumos)
    sign_in_as users(:medico)
  end

  def atencion_con_toma(paciente, motivo, signos)
    atencion = Atencion.create!(paciente: paciente, motivo_consulta: motivo, hora_llegada: 10.minutes.ago)
    toma = atencion.tomas.new(signos.to_h.merge(registrada_por: users(:enfermero)))
    Triage::ValoradorToma.new.valorar(toma).save!
    atencion
  end

  test "el médico ve el plan tentativo: el más grave atiende ahora y el siguiente espera" do
    get atencion_plan_path(@jose)
    assert_response :success
    assert_match "Atender ahora", response.body
    assert_match "Paredes Andrea", response.body

    get atencion_plan_path(@valentina)
    assert_match "Esperar recurso", response.body
  end

  test "confirmar guarda el plan, reserva los insumos y pasa la atención a en atención" do
    assert_difference("PlanAtencion.count") do
      post atencion_plan_path(@jose)
    end

    assert_redirected_to atencion_plan_path(@jose)
    plan = @jose.reload.plan_atencion
    assert @jose.en_atencion?
    assert plan.atender?
    assert_equal medicos(:paredes), plan.especialista
    assert_equal users(:medico), plan.confirmado_por
    assert_equal 2, insumos(:gasas).reload.stock_reservado
    assert_equal [ [ insumos(:gasas), 2 ] ], plan.reservas_insumo.map { |reserva| [ reserva.insumo, reserva.cantidad ] }
  end

  test "un plan confirmado ocupa al especialista para los demás pacientes" do
    post atencion_plan_path(@jose)

    estado = Triage::CargadorEstadoRecursos.new(ahora: Time.current).cargar
    assert_equal @jose.reload.plan_atencion.fin_estimado, estado.medico_ocupado_hasta(medicos(:paredes))
  end

  test "cerrar finaliza la atención, libera al médico y descuenta los insumos del stock" do
    post atencion_plan_path(@jose)

    post atencion_cierre_path(@jose)

    assert_redirected_to atencion_plan_path(@jose)
    assert @jose.reload.finalizada?
    gasas = insumos(:gasas).reload
    assert_equal [ 98, 0 ], [ gasas.stock_disponible, gasas.stock_reservado ]
    assert_nil Triage::CargadorEstadoRecursos.new(ahora: Time.current).cargar.medico_ocupado_hasta(medicos(:paredes))
  end

  test "no se cierra una atención que no está en atención" do
    post atencion_cierre_path(@valentina)

    assert_redirected_to atencion_path(@valentina)
    assert @valentina.reload.en_espera?
  end

  test "no se confirma un plan que recomienda derivar" do
    sin_especialista = MotivoConsulta.create!(nombre: "Abdomen agudo", especialidad: especialidades(:cirugia),
                                              duracion_estimada_minutos: 90)
    @jose.update!(motivo_consulta: sin_especialista)

    get atencion_plan_path(@jose)
    assert_match "No hay especialista de Cirugía General en turno", response.body

    assert_no_difference("PlanAtencion.count") { post atencion_plan_path(@jose) }
    assert @jose.reload.en_espera?
  end

  test "derivar: dropdown dependiente Tipo de red → Hospital y motivo obligatorio" do
    get new_atencion_derivacion_path(@valentina)
    assert_response :success
    assert_select "[data-dependent-select-url-value=?]", hospitales_tipo_red_path(":id")

    post atencion_derivacion_path(@valentina), params: { plan_atencion: {
      tipo_red_id: tipos_red(:publica).id, hospital_destino_id: hospitales_referencia(:norte).id, motivo_derivacion: ""
    } }
    assert_response :unprocessable_content
    assert @valentina.reload.en_espera?

    post atencion_derivacion_path(@valentina), params: { plan_atencion: {
      tipo_red_id: tipos_red(:publica).id, hospital_destino_id: hospitales_referencia(:norte).id,
      motivo_derivacion: "Requiere UCI pediátrica"
    } }
    assert_redirected_to atencion_plan_path(@valentina)
    assert @valentina.reload.derivada?
    assert_equal hospitales_referencia(:norte), @valentina.plan_atencion.hospital_destino
  end

  test "el back-end rechaza un hospital de otro tipo de red aunque se manipule el formulario" do
    post atencion_derivacion_path(@valentina), params: { plan_atencion: {
      tipo_red_id: tipos_red(:privada).id, hospital_destino_id: hospitales_referencia(:norte).id, motivo_derivacion: "x"
    } }

    assert_response :unprocessable_content
    assert_match "no pertenece al tipo de red seleccionado", response.body
  end

  test "el endpoint JSON entrega los hospitales del tipo de red" do
    get hospitales_tipo_red_path(tipos_red(:publica)), as: :json

    assert_equal [ "Hospital de Especialidades del Norte" ], response.parsed_body.map { |hospital| hospital["nombre"] }
  end

  test "el enfermero no confirma, no deriva ni cierra" do
    sign_in_as users(:enfermero)

    assert_no_difference("PlanAtencion.count") do
      post atencion_plan_path(@jose)
      post atencion_derivacion_path(@valentina), params: { plan_atencion: { motivo_derivacion: "x" } }
    end
    get atencion_plan_path(@jose)
    assert_response :success
    assert_select "button", text: "Confirmar plan", count: 0
  end
end
