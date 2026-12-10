require "test_helper"

class PlanAtencionTest < ActiveSupport::TestCase
  setup do
    @atencion = atenciones(:valentina_en_espera)
    @ahora = Time.current.change(sec: 0)
  end

  def plan(**atributos)
    PlanAtencion.new({ atencion: @atencion, confirmado_por: users(:medico) }.merge(atributos))
  end

  test "un plan confirmado necesita especialista, inicio y fin" do
    sin_datos = plan(salida: "esperar")

    assert_not sin_datos.valid?
    assert sin_datos.errors.added?(:especialista, :blank)
    assert sin_datos.errors.added?(:inicio_estimado, :blank)

    completo = plan(salida: "esperar", especialista: medicos(:paredes),
                    inicio_estimado: @ahora, fin_estimado: @ahora + 30.minutes)
    assert completo.valid?
  end

  test "el fin estimado debe ser posterior al inicio" do
    invertido = plan(salida: "atender", especialista: medicos(:paredes),
                     inicio_estimado: @ahora, fin_estimado: @ahora)

    assert_not invertido.valid?
    assert invertido.errors.added?(:fin_estimado, :posterior_al_inicio)
  end

  test "una derivación necesita hospital y motivo, pero no especialista" do
    sin_datos = plan(salida: "derivar")
    assert_not sin_datos.valid?
    assert sin_datos.errors.added?(:hospital_destino, :blank)
    assert sin_datos.errors.added?(:motivo_derivacion, :blank)

    derivacion = plan(salida: "derivar", hospital_destino: hospitales_referencia(:norte), motivo_derivacion: "Sin cirujano")
    assert derivacion.valid?
  end

  test "el back-end rechaza un hospital que no pertenece al tipo de red elegido" do
    derivacion = plan(salida: "derivar", hospital_destino: hospitales_referencia(:norte), motivo_derivacion: "x",
                      tipo_red_id: tipos_red(:privada).id)

    assert_not derivacion.valid?
    assert derivacion.errors.added?(:hospital_destino, :no_pertenece_a_tipo_red)
  end

  test "la base de datos rechaza un plan sin especialista aunque se salte el modelo" do
    sin_especialista = plan(salida: "atender", inicio_estimado: @ahora, fin_estimado: @ahora + 30.minutes)

    assert_raises(ActiveRecord::StatementInvalid) { sin_especialista.save!(validate: false) }
  end

  test "una atención tiene un solo plan" do
    plan(salida: "derivar", hospital_destino: hospitales_referencia(:norte), motivo_derivacion: "x").save!
    segundo = plan(salida: "derivar", hospital_destino: hospitales_referencia(:norte), motivo_derivacion: "y")

    assert_not segundo.valid?
    assert segundo.errors.added?(:atencion_id, :taken, value: @atencion.id)
  end
end
