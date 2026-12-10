require "test_helper"

class InsumoTest < ActiveSupport::TestCase
  test "el stock libre es el disponible menos el reservado" do
    insumo = Insumo.new(stock_disponible: 10, stock_reservado: 3)

    assert_equal 7, insumo.stock_libre
  end

  test "el stock disponible no puede quedar por debajo del reservado" do
    insumo = insumos(:gasas)
    insumo.stock_reservado = 5
    insumo.stock_disponible = 4

    assert_not insumo.valid?
    assert insumo.errors.added?(:stock_disponible, :menor_que_reservado, reservado: 5)
  end
end
