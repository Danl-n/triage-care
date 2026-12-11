require "test_helper"

class Triage::DisponibilidadTest < ActiveSupport::TestCase
  include RecursosDePrueba

  test "presencial libre: disponible desde ahora" do
    estrategia = Triage::DisponibilidadPresencial.new

    assert_equal CATORCE, estrategia.disponible_desde(turno(CIRUJANO), ahora: CATORCE, ocupado_hasta: nil)
  end

  test "presencial ocupado: disponible desde el fin de su ocupación" do
    estrategia = Triage::DisponibilidadPresencial.new
    fin = CATORCE + 20.minutes

    assert_equal fin, estrategia.disponible_desde(turno(ANESTESISTA), ahora: CATORCE, ocupado_hasta: fin)
  end

  test "una ocupación que ya terminó no retrasa al médico" do
    estrategia = Triage::DisponibilidadPresencial.new

    assert_equal CATORCE, estrategia.disponible_desde(turno(CIRUJANO), ahora: CATORCE, ocupado_hasta: CATORCE - 5.minutes)
  end

  test "de llamada sin ocupar: ahora más el tiempo de llegada" do
    estrategia = Triage::DisponibilidadDeLlamada.new

    assert_equal CATORCE + 25.minutes,
                 estrategia.disponible_desde(turno(CARDIOLOGO, "de_llamada", 25), ahora: CATORCE, ocupado_hasta: nil)
  end

  test "de llamada ocupado: ya está en el hospital, disponible al terminar su ocupación" do
    estrategia = Triage::DisponibilidadDeLlamada.new
    fin = CATORCE + 10.minutes

    assert_equal fin, estrategia.disponible_desde(turno(CARDIOLOGO, "de_llamada", 25), ahora: CATORCE, ocupado_hasta: fin)
  end

  test "solo hay que convocar al médico de llamada que no está ocupado" do
    de_llamada = Triage::DisponibilidadDeLlamada.new

    assert de_llamada.por_convocar?(ocupado_hasta: nil)
    assert_not de_llamada.por_convocar?(ocupado_hasta: CATORCE + 10.minutes)
    assert_not Triage::DisponibilidadPresencial.new.por_convocar?(ocupado_hasta: nil)
  end

  test "la fábrica elige la estrategia según la modalidad del turno" do
    assert_instance_of Triage::DisponibilidadPresencial, Triage::FabricaDisponibilidad.para("presencial")
    assert_instance_of Triage::DisponibilidadDeLlamada, Triage::FabricaDisponibilidad.para("de_llamada")
    assert_raises(ArgumentError) { Triage::FabricaDisponibilidad.para("remoto") }
  end
end
