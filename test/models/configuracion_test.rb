require "test_helper"

class ConfiguracionTest < ActiveSupport::TestCase
  test "actual crea la fila la primera vez y después devuelve la misma" do
    assert_difference("Configuracion.count", 1) { Configuracion.actual }
    assert_no_difference("Configuracion.count") { Configuracion.actual }
  end

  test "PostgreSQL no permite una segunda fila" do
    Configuracion.actual

    assert_raises(ActiveRecord::RecordNotUnique) { Configuracion.create! }
  end

  test "sin hora simulada, ahora es la hora real" do
    freeze_time do
      assert_equal Time.current, Configuracion.ahora
    end
  end

  test "con hora simulada, ahora es la hora simulada" do
    simulada = Time.zone.parse("2026-12-10 14:00")
    Configuracion.actual.update!(hora_simulada: simulada)

    assert_equal simulada, Configuracion.ahora
    assert Configuracion.actual.hora_simulada?
  end

  test "la hora simulada también vale para validar la llegada de una atención" do
    Configuracion.actual.update!(hora_simulada: 2.hours.ago)
    atencion = Atencion.new(paciente: pacientes(:jose), motivo_consulta: motivos_consulta(:herida),
                            hora_llegada: 1.hour.ago)

    assert_not atencion.valid?
    assert atencion.errors.added?(:hora_llegada, :no_futura)
  end
end
