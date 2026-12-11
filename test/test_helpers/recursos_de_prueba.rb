# Recursos de prueba para los servicios de la etapa 2. Igual que SignosDePrueba, son objetos Data
# (inmutables) y no registros de la base: a los servicios solo les importan los métodos que llaman.
module RecursosDePrueba
  Especialidad = Data.define(:id, :nombre)
  Medico = Data.define(:id, :especialidad_id, :nombre_completo)
  Turno = Data.define(:medico, :modalidad, :tiempo_llegada_minutos)
  Insumo = Data.define(:id, :nombre)

  Quirofano = Data.define(:id, :nombre, :estado) do
    def mantenimiento?
      estado == "mantenimiento"
    end
  end

  InsumoRequerido = Data.define(:insumo, :cantidad) do
    def insumo_id
      insumo.id
    end
  end

  Motivo = Data.define(:especialidad, :requiere_quirofano, :requiere_anestesista,
                       :duracion_estimada_minutos, :insumos_requeridos) do
    def especialidad_id
      especialidad.id
    end
  end

  Nivel = Data.define(:nombre, :limite_derivacion_minutos)
  Atencion = Data.define(:id, :motivo_consulta, :nivel_riesgo)

  CATORCE = Time.zone.parse("2026-12-10 14:00")

  CIRUGIA = Especialidad.new(id: 1, nombre: "Cirugía General")
  ANESTESIOLOGIA = Especialidad.new(id: 2, nombre: "Anestesiología")
  CARDIOLOGIA = Especialidad.new(id: 3, nombre: "Cardiología")

  CIRUJANO = Medico.new(id: 1, especialidad_id: CIRUGIA.id, nombre_completo: "Mendoza Carlos")
  ANESTESISTA = Medico.new(id: 2, especialidad_id: ANESTESIOLOGIA.id, nombre_completo: "Vera Lucía")
  CARDIOLOGO = Medico.new(id: 3, especialidad_id: CARDIOLOGIA.id, nombre_completo: "Andrade Sofía")

  ALTO = Nivel.new(nombre: "Alto", limite_derivacion_minutos: 30)
  MEDIO = Nivel.new(nombre: "Medio", limite_derivacion_minutos: 60)
  BAJO = Nivel.new(nombre: "Bajo", limite_derivacion_minutos: 240)

  GASAS = Insumo.new(id: 1, nombre: "Gasas estériles")
  QUIROFANO_1 = Quirofano.new(id: 1, nombre: "Quirófano 1", estado: "disponible")

  ABDOMEN_AGUDO = Motivo.new(especialidad: CIRUGIA, requiere_quirofano: true, requiere_anestesista: true,
                             duracion_estimada_minutos: 90,
                             insumos_requeridos: [ InsumoRequerido.new(insumo: GASAS, cantidad: 2) ])
  DOLOR_TORACICO = Motivo.new(especialidad: CARDIOLOGIA, requiere_quirofano: false, requiere_anestesista: false,
                              duracion_estimada_minutos: 30, insumos_requeridos: [])
  HERIDA_QUIRURGICA = Motivo.new(especialidad: CIRUGIA, requiere_quirofano: false, requiere_anestesista: false,
                                 duracion_estimada_minutos: 30, insumos_requeridos: [])

  def turno(medico, modalidad = "presencial", llegada = 0)
    Turno.new(medico: medico, modalidad: modalidad, tiempo_llegada_minutos: llegada)
  end

  # Ejemplo 4 del enunciado, a las 14:00: cirujano general presencial libre, anestesista presencial
  # ocupado hasta las 14:20, quirófano libre y cardiólogo solo de llamada (llega en 25 min).
  def estado_ejemplo_4(anestesista_ocupado_hasta: CATORCE + 20.minutes, stock_gasas: 10, quirofanos: [ QUIROFANO_1 ])
    Triage::EstadoRecursos.new(
      turnos: [ turno(CIRUJANO), turno(ANESTESISTA), turno(CARDIOLOGO, "de_llamada", 25) ],
      quirofanos: quirofanos,
      stock_libre: { GASAS.id => stock_gasas },
      medicos_ocupados: { ANESTESISTA.id => anestesista_ocupado_hasta },
      especialidad_anestesia_id: ANESTESIOLOGIA.id
    )
  end
end
