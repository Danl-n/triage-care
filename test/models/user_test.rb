require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "downcases and strips email_address" do
    user = User.new(email_address: " DOWNCASED@EXAMPLE.COM ")
    assert_equal("downcased@example.com", user.email_address)
  end

  test "tiene los permisos de su rol" do
    assert users(:enfermero).puede?("pacientes:crear")
    assert_not users(:enfermero).puede?("planes:confirmar")
  end

  test "suma los permisos especiales a los de su rol" do
    assert users(:coordinador).puede?("planes:confirmar")
    assert users(:coordinador).puede?("motivos_consulta:gestionar")
    assert_not users(:medico).puede?("motivos_consulta:gestionar")
  end

  test "el rol es obligatorio" do
    user = User.new(email_address: "sin-rol@example.com", password: "clave")

    assert_not user.valid?
    assert user.errors.added?(:rol, :blank)
  end
end
