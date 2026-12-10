require "test_helper"

# Ejemplo 4 del enunciado, con la hora simulada a las 14:00.
class Triage::AsignadorRecursosTest < ActiveSupport::TestCase
  include RecursosDePrueba

  setup do
    @asignador = Triage::AsignadorRecursos.new(reloj: Triage::RelojSimulado.new(CATORCE))
    @paciente_1 = Atencion.new(id: 1, motivo_consulta: ABDOMEN_AGUDO, nivel_riesgo: ALTO)
    @paciente_2 = Atencion.new(id: 2, motivo_consulta: DOLOR_TORACICO, nivel_riesgo: MEDIO)
  end

  test "ejemplo 4: el paciente 1 espera al anestesista y el paciente 2 llama al cardiólogo" do
    plan_1, plan_2 = @asignador.asignar([ @paciente_1, @paciente_2 ], estado_ejemplo_4)

    assert_equal "esperar", plan_1.salida
    assert_equal CATORCE + 20.minutes, plan_1.inicio
    assert_equal CATORCE + 110.minutes, plan_1.fin

    assert_equal "llamar", plan_2.salida
    assert_equal CARDIOLOGO, plan_2.especialista.recurso
    assert_equal CATORCE + 25.minutes, plan_2.inicio
    assert_equal CATORCE + 55.minutes, plan_2.fin
  end

  test "ejemplo 4, variante: con el anestesista ocupado hasta las 14:45 el paciente 1 se deriva" do
    plan_1, plan_2 = @asignador.asignar([ @paciente_1, @paciente_2 ],
                                        estado_ejemplo_4(anestesista_ocupado_hasta: CATORCE + 45.minutes))

    assert plan_1.derivar?
    assert_match "45 min", plan_1.razon
    assert_equal "llamar", plan_2.salida
  end

  test "el más grave gana: el siguiente paciente ve ocupados los recursos reservados en memoria" do
    paciente_3 = Atencion.new(id: 3, motivo_consulta: HERIDA_QUIRURGICA, nivel_riesgo: MEDIO)

    _plan_1, plan_3 = @asignador.asignar([ @paciente_1, paciente_3 ], estado_ejemplo_4)

    # El cirujano queda reservado para el paciente 1 hasta las 15:50: el paciente 3 tendría que
    # esperar 110 min, más que el límite de 60 del nivel Medio.
    assert plan_3.derivar?
    assert_equal CATORCE + 110.minutes, plan_3.inicio
  end

  test "un plan derivado no reserva recursos" do
    paciente_3 = Atencion.new(id: 3, motivo_consulta: HERIDA_QUIRURGICA, nivel_riesgo: MEDIO)
    estado = estado_ejemplo_4(anestesista_ocupado_hasta: CATORCE + 45.minutes)

    plan_1, plan_3 = @asignador.asignar([ @paciente_1, paciente_3 ], estado)

    assert plan_1.derivar?
    assert_equal "atender", plan_3.salida
  end

  test "los insumos reservados por un paciente no le alcanzan al siguiente" do
    otro_abdomen = Atencion.new(id: 3, motivo_consulta: ABDOMEN_AGUDO, nivel_riesgo: MEDIO)

    _plan_1, plan_3 = @asignador.asignar([ @paciente_1, otro_abdomen ], estado_ejemplo_4(stock_gasas: 3))

    assert plan_3.derivar?
    assert_match "Gasas estériles", plan_3.razon
  end
end
