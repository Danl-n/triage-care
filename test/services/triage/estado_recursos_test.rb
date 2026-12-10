require "test_helper"

class Triage::EstadoRecursosTest < ActiveSupport::TestCase
  include RecursosDePrueba

  test "filtra los turnos por especialidad y reconoce a los anestesistas" do
    estado = estado_ejemplo_4

    assert_equal [ CIRUJANO ], estado.turnos_de_especialidad(CIRUGIA.id).map(&:medico)
    assert_equal [ ANESTESISTA ], estado.turnos_de_anestesia.map(&:medico)
  end

  test "los insumos alcanzan si el stock libre cubre la cantidad requerida" do
    requeridos = [ InsumoRequerido.new(insumo: GASAS, cantidad: 2) ]

    assert_empty estado_ejemplo_4(stock_gasas: 2).insumos_faltantes(requeridos)
    assert_equal requeridos, estado_ejemplo_4(stock_gasas: 1).insumos_faltantes(requeridos)
  end

  test "reservar ocupa a los médicos y al quirófano hasta el fin del plan y aparta los insumos" do
    estado = estado_ejemplo_4
    fin = CATORCE + 90.minutes
    plan = Triage::PlanTentativo.new(
      atencion: nil, salida: "esperar", razon: "", inicio: CATORCE, fin: fin, limite_derivacion_hasta: nil,
      especialista: Triage::Asignacion.new(recurso: CIRUJANO, disponible_desde: CATORCE, modalidad: "presencial"),
      anestesista: Triage::Asignacion.new(recurso: ANESTESISTA, disponible_desde: CATORCE, modalidad: "presencial"),
      quirofano: Triage::Asignacion.new(recurso: QUIROFANO_1, disponible_desde: CATORCE, modalidad: nil),
      insumos_requeridos: ABDOMEN_AGUDO.insumos_requeridos, insumos_faltantes: []
    )

    estado.reservar(plan)

    assert_equal fin, estado.medico_ocupado_hasta(CIRUJANO)
    assert_equal fin, estado.medico_ocupado_hasta(ANESTESISTA)
    assert_equal fin, estado.quirofano_ocupado_hasta(QUIROFANO_1)
    assert_equal 8, estado.stock_libre(GASAS.id)
  end
end
