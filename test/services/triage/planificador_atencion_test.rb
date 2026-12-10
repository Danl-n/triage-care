require "test_helper"

class Triage::PlanificadorAtencionTest < ActiveSupport::TestCase
  include RecursosDePrueba

  def planificar(motivo, nivel = ALTO, estado = estado_ejemplo_4)
    planificador = Triage::PlanificadorAtencion.new(reloj: Triage::RelojSimulado.new(CATORCE))
    planificador.planificar(Atencion.new(id: 1, motivo_consulta: motivo, nivel_riesgo: nivel), estado)
  end

  test "el inicio es el más tardío entre especialista, anestesista y quirófano; el fin suma la duración" do
    plan = planificar(ABDOMEN_AGUDO)

    assert_equal CIRUJANO, plan.especialista.recurso
    assert_equal ANESTESISTA, plan.anestesista.recurso
    assert_equal CATORCE + 20.minutes, plan.anestesista.disponible_desde
    assert_equal QUIROFANO_1, plan.quirofano.recurso
    assert_equal CATORCE + 20.minutes, plan.inicio
    assert_equal CATORCE + 110.minutes, plan.fin
    assert_equal CATORCE + 30.minutes, plan.limite_derivacion_hasta
  end

  test "no busca anestesista ni quirófano si el motivo no los requiere" do
    plan = planificar(HERIDA_QUIRURGICA)

    assert_nil plan.anestesista
    assert_nil plan.quirofano
    assert_equal "atender", plan.salida
    assert_equal CATORCE, plan.inicio
  end

  test "si el único quirófano está en mantenimiento, recomienda derivar" do
    en_mantenimiento = QUIROFANO_1.with(estado: "mantenimiento")

    plan = planificar(ABDOMEN_AGUDO, ALTO, estado_ejemplo_4(quirofanos: [ en_mantenimiento ]))

    assert plan.derivar?
    assert_nil plan.quirofano
    assert_match "quirófano", plan.razon
  end

  test "si faltan insumos, recomienda derivar e informa cuáles" do
    plan = planificar(ABDOMEN_AGUDO, ALTO, estado_ejemplo_4(stock_gasas: 1))

    assert plan.derivar?
    assert_equal [ GASAS ], plan.insumos_faltantes.map(&:insumo)
  end
end
