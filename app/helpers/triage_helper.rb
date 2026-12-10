module TriageHelper
  def escala_spo2(atencion)
    atencion.usa_escala_spo2_2? ? "Escala 2" : "Escala 1"
  end

  # 36.8 → "36,8 °C" (la coma decimal sale del locale :es).
  def temperatura(valor)
    valor.present? ? "#{number_with_precision(valor, precision: 1)} °C" : ""
  end

  def hora(valor)
    valor.present? ? l(valor, format: "%H:%M") : ""
  end

  def texto_salida(salida)
    texto_enum(PlanAtencion, :salida, salida)
  end

  # Etiqueta con el color de la salida del plan (ver .etiqueta--salida-* en application.css).
  def etiqueta_salida(salida)
    tag.span(texto_salida(salida), class: "etiqueta etiqueta--salida-#{salida}")
  end

  # Etiqueta con el color del nivel de riesgo: "Bajo-medio" → etiqueta--bajo-medio.
  def etiqueta_nivel(nivel)
    return "" if nivel.nil?

    tag.span(nivel.nombre, class: "etiqueta etiqueta--#{nivel.nombre.parameterize}")
  end

  # Quién confirmó: el nombre del médico vinculado a la cuenta o, si no tiene, su correo.
  def nombre_usuario(usuario)
    usuario.medico&.nombre_completo || usuario.email_address
  end

  # "Mendoza Carlos (presencial)" a partir de una Triage::Asignacion de un médico.
  def medico_asignado(asignacion)
    "#{asignacion.recurso.nombre_completo} (#{texto_enum(Turno, :modalidad, asignacion.modalidad)})"
  end

  # Pie con la hora que usa el sistema, indicando si es simulada.
  def hora_del_sistema
    configuracion = Configuracion.actual
    texto = "Hora del sistema: #{fecha_hora(configuracion.ahora)}"
    configuracion.hora_simulada? ? "#{texto} (simulada)" : "#{texto} (real)"
  end
end
