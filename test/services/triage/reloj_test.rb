require "test_helper"

# Los dos relojes tienen la misma interfaz (#ahora): quien los usa no sabe cuál recibe (duck typing).
class Triage::RelojTest < ActiveSupport::TestCase
  test "el reloj real devuelve la hora actual" do
    freeze_time do
      assert_equal Time.current, Triage::RelojReal.new.ahora
    end
  end

  test "el reloj simulado siempre devuelve la hora fijada" do
    hora = Time.zone.parse("2026-12-10 14:00")

    assert_equal hora, Triage::RelojSimulado.new(hora).ahora
  end

  test "la configuración entrega el reloj que corresponde" do
    assert_instance_of Triage::RelojReal, Configuracion.actual.reloj

    Configuracion.actual.update!(hora_simulada: Time.zone.parse("2026-12-10 14:00"))
    assert_instance_of Triage::RelojSimulado, Configuracion.actual.reloj
  end
end
