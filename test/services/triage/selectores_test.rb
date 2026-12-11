require "test_helper"

class Triage::SelectoresTest < ActiveSupport::TestCase
  include RecursosDePrueba

  CARDIOLOGO_2 = RecursosDePrueba::Medico.new(id: 4, especialidad_id: 3, nombre_completo: "Ríos Pablo")

  def estado(turnos: [], quirofanos: [], medicos_ocupados: {}, quirofanos_ocupados: {})
    Triage::EstadoRecursos.new(turnos: turnos, quirofanos: quirofanos, stock_libre: {},
                               medicos_ocupados: medicos_ocupados, quirofanos_ocupados: quirofanos_ocupados,
                               especialidad_anestesia_id: ANESTESIOLOGIA.id)
  end

  test "elige al médico que estará disponible primero" do
    turnos = [ turno(CARDIOLOGO, "de_llamada", 25), turno(CARDIOLOGO_2, "presencial") ]
    situacion = estado(turnos: turnos, medicos_ocupados: { CARDIOLOGO_2.id => CATORCE + 40.minutes })

    asignacion = Triage::SelectorMedico.new(ahora: CATORCE).elegir(turnos, situacion)

    assert_equal CARDIOLOGO, asignacion.recurso
    assert_equal CATORCE + 25.minutes, asignacion.disponible_desde
    assert asignacion.de_llamada?
    assert asignacion.por_convocar?
  end

  test "un médico de llamada ocupado ya está en el hospital: no hay que convocarlo" do
    turnos = [ turno(CARDIOLOGO, "de_llamada", 25) ]
    situacion = estado(turnos: turnos, medicos_ocupados: { CARDIOLOGO.id => CATORCE + 55.minutes })

    asignacion = Triage::SelectorMedico.new(ahora: CATORCE).elegir(turnos, situacion)

    assert_equal CATORCE + 55.minutes, asignacion.disponible_desde
    assert_not asignacion.por_convocar?
  end

  test "en un empate gana el médico presencial" do
    turnos = [ turno(CARDIOLOGO, "de_llamada", 20), turno(CARDIOLOGO_2, "presencial") ]
    situacion = estado(turnos: turnos, medicos_ocupados: { CARDIOLOGO_2.id => CATORCE + 20.minutes })

    asignacion = Triage::SelectorMedico.new(ahora: CATORCE).elegir(turnos, situacion)

    assert_equal CARDIOLOGO_2, asignacion.recurso
    assert_not asignacion.de_llamada?
  end

  test "sin turnos no hay médico" do
    assert_nil Triage::SelectorMedico.new(ahora: CATORCE).elegir([], estado)
  end

  test "elige el quirófano libre más pronto y descarta los que están en mantenimiento" do
    en_mantenimiento = Quirofano.new(id: 2, nombre: "Quirófano 2", estado: "mantenimiento")
    ocupado = Quirofano.new(id: 3, nombre: "Quirófano 3", estado: "disponible")
    quirofanos = [ en_mantenimiento, ocupado, QUIROFANO_1 ]
    situacion = estado(quirofanos: quirofanos,
                       quirofanos_ocupados: { QUIROFANO_1.id => CATORCE + 30.minutes, ocupado.id => CATORCE + 10.minutes })

    asignacion = Triage::SelectorQuirofano.new(ahora: CATORCE).elegir(quirofanos, situacion)

    assert_equal ocupado, asignacion.recurso
    assert_equal CATORCE + 10.minutes, asignacion.disponible_desde
  end

  test "si todos los quirófanos están en mantenimiento no hay quirófano" do
    quirofanos = [ Quirofano.new(id: 2, nombre: "Quirófano 2", estado: "mantenimiento") ]

    assert_nil Triage::SelectorQuirofano.new(ahora: CATORCE).elegir(quirofanos, estado(quirofanos: quirofanos))
  end
end
