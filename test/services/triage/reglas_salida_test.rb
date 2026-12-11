require "test_helper"

# Chain of Responsibility: Derivar → Atender ahora → Llamar especialista → Esperar recurso.
# Cada prueba arma un contexto y comprueba qué eslabón lo resuelve.
class Triage::ReglasSalidaTest < ActiveSupport::TestCase
  include RecursosDePrueba

  def presencial(desde = CATORCE)
    Triage::Asignacion.new(recurso: CIRUJANO, disponible_desde: desde, modalidad: "presencial")
  end

  def contexto(**cambios)
    Triage::ContextoSalida.new(ahora: CATORCE, especialista: presencial, recursos_faltantes: [],
                               insumos_faltantes: [], inicio: CATORCE, limite_derivacion_minutos: 30).with(**cambios)
  end

  def resolver(**cambios)
    Triage::ReglasSalida.cadena.resolver(contexto(**cambios))
  end

  test "deriva si no hay especialista de esa especialidad en turno" do
    decision = resolver(especialista: nil, inicio: nil, recursos_faltantes: [ "especialista de Cardiología en turno" ])

    assert_equal "derivar", decision.salida
    assert_match "Cardiología", decision.razon
  end

  test "deriva si faltan insumos, aunque todo lo demás esté libre" do
    decision = resolver(insumos_faltantes: [ InsumoRequerido.new(insumo: GASAS, cantidad: 2) ])

    assert_equal "derivar", decision.salida
    assert_match "Gasas estériles", decision.razon
  end

  test "deriva si el tiempo hasta el inicio supera el límite del nivel" do
    decision = resolver(especialista: presencial(CATORCE + 31.minutes), inicio: CATORCE + 31.minutes)

    assert_equal "derivar", decision.salida
    assert_match "31 min", decision.razon
  end

  test "un inicio justo en el límite no se deriva" do
    assert_equal "esperar", resolver(inicio: CATORCE + 30.minutes).salida
  end

  test "atiende ahora si el inicio es la hora actual" do
    assert_equal "atender", resolver.salida
  end

  test "llama al especialista si el elegido está de llamada y hay que convocarlo" do
    de_llamada = Triage::Asignacion.new(recurso: CARDIOLOGO, disponible_desde: CATORCE + 25.minutes,
                                        modalidad: "de_llamada", por_convocar: true)

    decision = resolver(especialista: de_llamada, inicio: CATORCE + 25.minutes)

    assert_equal "llamar", decision.salida
    assert_match "llega en 25 min", decision.razon
  end

  test "no llama al especialista de llamada que ya está en el hospital por otro plan: lo espera" do
    ya_convocado = Triage::Asignacion.new(recurso: CARDIOLOGO, disponible_desde: CATORCE + 25.minutes,
                                          modalidad: "de_llamada", por_convocar: false)

    assert_equal "esperar", resolver(especialista: ya_convocado, inicio: CATORCE + 25.minutes).salida
  end

  test "espera el recurso en cualquier otro caso" do
    assert_equal "esperar", resolver(inicio: CATORCE + 20.minutes).salida
  end

  test "derivar tiene prioridad sobre llamar: el orden de la cadena importa" do
    de_llamada = Triage::Asignacion.new(recurso: CARDIOLOGO, disponible_desde: CATORCE + 45.minutes,
                                        modalidad: "de_llamada", por_convocar: true)

    assert_equal "derivar", resolver(especialista: de_llamada, inicio: CATORCE + 45.minutes).salida
  end
end
