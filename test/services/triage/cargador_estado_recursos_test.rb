require "test_helper"

# El cargador es la única pieza que lee la base de datos: arma el EstadoRecursos con los turnos
# vigentes, la ocupación deducida de los planes en curso y el stock libre.
class Triage::CargadorEstadoRecursosTest < ActiveSupport::TestCase
  setup do
    # Una hora después del inicio del turno diurno del fixture. Se calcula desde el fixture para no
    # depender de la zona horaria (los fixtures guardan las horas en UTC).
    @ahora = turnos(:diurno).inicio + 1.hour
  end

  def cargar
    Triage::CargadorEstadoRecursos.new(ahora: @ahora).cargar
  end

  test "solo incluye los turnos vigentes a esa hora" do
    assert_equal [ medicos(:paredes) ], cargar.turnos.map(&:medico)

    @ahora = turnos(:diurno).fin + 1.hour
    assert_empty cargar.turnos
  end

  test "reconoce la especialidad de anestesia por su nombre" do
    Turno.create!(medico: medicos(:vera), inicio: @ahora - 1.hour, fin: @ahora + 1.hour,
                  modalidad: "presencial", tiempo_llegada_minutos: 0)

    assert_equal [ medicos(:vera) ], cargar.turnos_de_anestesia.map(&:medico)
  end

  test "deduce la ocupación de los planes de atenciones en curso" do
    atencion = atenciones(:valentina_en_espera)
    fin = @ahora + 20.minutes
    PlanAtencion.create!(atencion: atencion, salida: "atender", especialista: medicos(:paredes),
                         anestesista: medicos(:vera), quirofano: quirofanos(:uno), inicio_estimado: @ahora - 10.minutes,
                         fin_estimado: fin, confirmado_por: users(:medico))

    assert_nil cargar.medico_ocupado_hasta(medicos(:paredes)), "en espera todavía no ocupa recursos"

    atencion.update!(estado: "en_atencion")
    estado = cargar
    assert_equal fin, estado.medico_ocupado_hasta(medicos(:paredes))
    assert_equal fin, estado.medico_ocupado_hasta(medicos(:vera))
    assert_equal fin, estado.quirofano_ocupado_hasta(quirofanos(:uno))
  end

  test "el stock libre descuenta lo reservado" do
    insumos(:gasas).update!(stock_reservado: 30)

    assert_equal 70, cargar.stock_libre(insumos(:gasas).id)
  end
end
