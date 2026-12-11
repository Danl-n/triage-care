# Datos iniciales de TriageCare. Todo es idempotente (find_or_create_by!): se puede
# ejecutar varias veces sin duplicar nada. En Render corre en cada deploy.

# --- Roles y permisos --------------------------------------------------------
# La matriz vive en un YAML que también leen los fixtures de las pruebas (una sola fuente).
# Cada deploy agrega los permisos que falten; nunca quita los que ya tiene un rol.
matriz = YAML.load_file(Rails.root.join("db/seeds/roles_permisos.yml"))

permisos = matriz["permisos"].to_h do |codigo, descripcion|
  [ codigo, Permiso.find_or_create_by!(codigo: codigo) { |nuevo| nuevo.descripcion = descripcion } ]
end

roles = matriz["roles"].to_h do |clave, datos|
  rol = Rol.find_or_create_by!(nombre: datos["nombre"]) { |nuevo| nuevo.descripcion = datos["descripcion"] }
  datos["permisos"].each { |codigo| rol.rol_permisos.find_or_create_by!(permiso: permisos.fetch(codigo)) }
  [ clave, rol ]
end

# --- Usuarios ----------------------------------------------------------------
# Las contraseñas se leen del entorno y no tienen valor por defecto (fail fast).
User.find_or_create_by!(email_address: ENV.fetch("TRIAGE_CARE_ADMIN_EMAIL", "admin@triagecare.ec")) do |user|
  user.password = ENV.fetch("TRIAGE_CARE_ADMIN_PASSWORD")
  user.rol = roles.fetch("administrador")
end

# Usuarios de demostración: uno por rol, más el médico coordinador. Comparten la contraseña de demo.
crear_usuario_demo = lambda do |correo, rol|
  User.find_or_create_by!(email_address: correo) do |user|
    user.password = ENV.fetch("TRIAGE_CARE_DEMO_PASSWORD")
    user.rol = roles.fetch(rol)
  end
end

enfermero = crear_usuario_demo.call("enfermero@triagecare.ec", "enfermero")
usuario_medico = crear_usuario_demo.call("medico@triagecare.ec", "medico")
coordinador = crear_usuario_demo.call("coordinador@triagecare.ec", "medico")
coordinador.usuario_permisos.find_or_create_by!(permiso: permisos.fetch("motivos_consulta:gestionar"))

# --- Provincias y cantones del Ecuador ---------------------------------------
YAML.load_file(Rails.root.join("db/seeds/provincias_cantones.yml")).each do |datos|
  provincia = Provincia.find_or_create_by!(codigo: datos["codigo"]) do |nueva|
    nueva.nombre = datos["nombre"]
  end

  datos["cantones"].each do |nombre_canton|
    provincia.cantones.find_or_create_by!(nombre: nombre_canton)
  end
end

# --- Niveles de riesgo (NEWS2) -----------------------------------------------
# Solo se crean una vez: después, los tiempos se editan desde el admin y no se sobrescriben.
[
  { prioridad: 1, nombre: "Alto",       criterio: "NEWS2 de 7 o más",
    espera_maxima_minutos: 0,  frecuencia_toma_minutos: 15,  limite_derivacion_minutos: 30 },
  { prioridad: 2, nombre: "Medio",      criterio: "NEWS2 de 5 a 6",
    espera_maxima_minutos: 15, frecuencia_toma_minutos: 60,  limite_derivacion_minutos: 60 },
  { prioridad: 3, nombre: "Bajo-medio", criterio: "Algún parámetro individual con 3 puntos",
    espera_maxima_minutos: 30, frecuencia_toma_minutos: 60,  limite_derivacion_minutos: 120 },
  { prioridad: 4, nombre: "Bajo",       criterio: "NEWS2 de 0 a 4",
    espera_maxima_minutos: 120, frecuencia_toma_minutos: 240, limite_derivacion_minutos: 240 }
].each do |nivel|
  NivelRiesgo.find_or_create_by!(nombre: nivel[:nombre]) do |nuevo|
    nuevo.assign_attributes(nivel)
  end
end

# --- Datos de ejemplo --------------------------------------------------------
especialidades = [
  "Medicina de Emergencias", "Cirugía General", "Anestesiología", "Traumatología",
  "Pediatría", "Ginecología y Obstetricia", "Cardiología"
].index_with { |nombre| Especialidad.find_or_create_by!(nombre: nombre) }

medicos = [
  [ "1712345675", "Andrea",  "Paredes",  "Medicina de Emergencias" ],
  [ "1709876542", "Carlos",  "Mendoza",  "Cirugía General" ],
  [ "0912345675", "Lucía",   "Vera",     "Anestesiología" ],
  [ "1722334453", "Pablo",   "Ríos",     "Anestesiología" ],
  [ "0104567896", "Jorge",   "Cárdenas", "Traumatología" ],
  [ "1803456787", "María",   "Salazar",  "Pediatría" ],
  [ "1105678914", "Diego",   "Ortega",   "Ginecología y Obstetricia" ],
  [ "1711223345", "Sofía",   "Andrade",  "Cardiología" ]
].to_h do |cedula, nombres, apellidos, especialidad|
  medico = Medico.find_or_create_by!(cedula: cedula) do |nuevo|
    nuevo.nombres = nombres
    nuevo.apellidos = apellidos
    nuevo.especialidad = especialidades.fetch(especialidad)
  end
  [ apellidos, medico ]
end

# Cuentas de usuario de los médicos de demostración (para saber quién confirma un plan).
{ "Mendoza" => usuario_medico, "Paredes" => coordinador }.each do |apellido, usuario|
  medico = medicos.fetch(apellido)
  medico.update!(usuario: usuario) if medico.usuario.nil?
end

# --- Escenario del Ejemplo 4 ---------------------------------------------------
# Todo el escenario de demostración gira alrededor de las 14:00 del día en que corren los seeds:
# los turnos lo cubren, la hora simulada se fija en esa hora y las atenciones llegan antes.
hoy = Time.zone.today.beginning_of_day
catorce = hoy + 14.hours

# Ejemplo 4: cirujano (Mendoza) y anestesista (Vera) presenciales; cardióloga (Andrade) solo de llamada, 25 min.
if Turno.none?
  dia = hoy + 7.hours..hoy + 19.hours
  noche = hoy + 19.hours..hoy + 31.hours

  [
    [ "Paredes",  dia,   "presencial", 0 ],
    [ "Mendoza",  dia,   "presencial", 0 ],
    [ "Vera",     dia,   "presencial", 0 ],
    [ "Ríos",     noche, "de_llamada", 30 ],
    [ "Cárdenas", dia,   "de_llamada", 20 ],
    [ "Salazar",  dia,   "presencial", 0 ],
    [ "Ortega",   noche, "de_llamada", 25 ],
    [ "Andrade",  dia,   "de_llamada", 25 ]
  ].each do |apellido, horario, modalidad, minutos|
    Turno.create!(medico: medicos.fetch(apellido), inicio: horario.begin, fin: horario.end,
                  modalidad: modalidad, tiempo_llegada_minutos: minutos)
  end
end

# La ocupación de los quirófanos se deduce de los planes en curso: el estado manual solo
# importa para "en mantenimiento" (el Quirófano 3 se descarta al asignar).
quirofanos = [
  [ "Quirófano 1", "disponible" ],
  [ "Quirófano 2", "disponible" ],
  [ "Quirófano 3", "mantenimiento" ]
].to_h do |nombre, estado|
  [ nombre, Quirofano.find_or_create_by!(nombre: nombre) { |nuevo| nuevo.estado = estado } ]
end

insumos = [
  [ "Suero fisiológico 0,9 % 1000 ml", "frasco",  50 ],
  [ "Gasas estériles",                 "paquete", 200 ],
  [ "Sutura absorbible 3-0",           "unidad",  40 ],
  [ "Kit de vía periférica",           "kit",     60 ],
  [ "Venda de yeso",                   "rollo",   30 ],
  [ "Kit de cirugía menor",            "kit",     10 ],
  [ "Kit de anestesia general",        "kit",     8 ],
  [ "Cilindro de oxígeno",             "cilindro", 12 ]
].to_h do |nombre, unidad, stock|
  [ nombre, Insumo.find_or_create_by!(nombre: nombre) { |nuevo| nuevo.unidad = unidad; nuevo.stock_disponible = stock } ]
end

[
  { nombre: "Dolor torácico agudo", especialidad: "Cardiología", quirofano: false, anestesista: false, duracion: 30,
    insumos: { "Kit de vía periférica" => 1, "Suero fisiológico 0,9 % 1000 ml" => 1, "Cilindro de oxígeno" => 1 } },
  { nombre: "Apendicitis aguda", especialidad: "Cirugía General", quirofano: true, anestesista: true, duracion: 90,
    insumos: { "Kit de anestesia general" => 1, "Kit de cirugía menor" => 1, "Gasas estériles" => 2, "Sutura absorbible 3-0" => 2 } },
  { nombre: "Fractura de extremidad", especialidad: "Traumatología", quirofano: false, anestesista: false, duracion: 60,
    insumos: { "Venda de yeso" => 3, "Gasas estériles" => 1 } },
  { nombre: "Herida cortante", especialidad: "Medicina de Emergencias", quirofano: false, anestesista: false, duracion: 30,
    insumos: { "Sutura absorbible 3-0" => 1, "Gasas estériles" => 2 } },
  { nombre: "Trabajo de parto", especialidad: "Ginecología y Obstetricia", quirofano: true, anestesista: true, duracion: 120,
    insumos: { "Kit de vía periférica" => 1, "Suero fisiológico 0,9 % 1000 ml" => 2, "Gasas estériles" => 4 } },
  { nombre: "Fiebre en menor de 5 años", especialidad: "Pediatría", quirofano: false, anestesista: false, duracion: 30,
    insumos: { "Kit de vía periférica" => 1 } },
  { nombre: "Abdomen agudo", especialidad: "Cirugía General", quirofano: true, anestesista: true, duracion: 90,
    insumos: { "Kit de anestesia general" => 1, "Kit de cirugía menor" => 1, "Gasas estériles" => 2 } },
  { nombre: "Fractura expuesta", especialidad: "Traumatología", quirofano: true, anestesista: true, duracion: 60,
    insumos: { "Kit de anestesia general" => 1, "Venda de yeso" => 2, "Gasas estériles" => 2 } }
].each do |datos|
  motivo = MotivoConsulta.find_or_create_by!(nombre: datos[:nombre]) do |nuevo|
    nuevo.especialidad = especialidades.fetch(datos[:especialidad])
    nuevo.requiere_quirofano = datos[:quirofano]
    nuevo.requiere_anestesista = datos[:anestesista]
    nuevo.duracion_estimada_minutos = datos[:duracion]
  end

  datos[:insumos].each do |nombre_insumo, cantidad|
    motivo.insumos_requeridos.find_or_create_by!(insumo: insumos.fetch(nombre_insumo)) do |nuevo|
      nuevo.cantidad = cantidad
    end
  end
end

redes = {
  "Red Pública Integral de Salud (RPIS)" => "MSP, IESS, ISSFA e ISSPOL",
  "Red Privada Complementaria (RPC)" => "Clínicas y hospitales privados con convenio"
}.to_h do |nombre, descripcion|
  [ nombre, TipoRed.find_or_create_by!(nombre: nombre) { |nueva| nueva.descripcion = descripcion } ]
end

[
  [ "Hospital de Especialidades del Norte", "Red Pública Integral de Salud (RPIS)" ],
  [ "Hospital Pediátrico Regional",          "Red Pública Integral de Salud (RPIS)" ],
  [ "Clínica Privada Los Andes",             "Red Privada Complementaria (RPC)" ]
].each do |nombre, red|
  HospitalReferencia.find_or_create_by!(nombre: nombre) { |nuevo| nuevo.tipo_red = redes.fetch(red) }
end

[
  [ "1304567124", "José Luis",    "Zambrano Cedeño", "1985-03-14", "masculino", "13", "Portoviejo" ],
  [ "0918765439", "Ana María",    "Torres León",     "1992-07-02", "femenino",  "09", "Guayaquil" ],
  [ "0603456716", "Luis Alberto", "Guamán Yépez",    "1958-11-20", "masculino", "06", "Riobamba" ],
  [ "1723450985", "Valentina",    "Cevallos Mora",   "2021-05-09", "femenino",  "17", "Quito" ],
  [ "1710101013", "Rosa Elena",   "Pazmiño Vaca",    "1974-01-30", "femenino",  "17", "Rumiñahui" ],
  [ "0902020205", "Miguel Ángel", "Franco Bajaña",   "2001-09-15", "masculino", "09", "Durán" ],
  [ "0103030300", "Carmen",       "Sarmiento Ochoa", "1966-12-03", "femenino",  "01", "Cuenca" ]
].each do |cedula, nombres, apellidos, nacimiento, sexo, codigo_provincia, canton|
  Paciente.find_or_create_by!(cedula: cedula) do |nuevo|
    nuevo.nombres = nombres
    nuevo.apellidos = apellidos
    nuevo.fecha_nacimiento = Date.parse(nacimiento)
    nuevo.sexo = sexo
    nuevo.canton = Provincia.find_by!(codigo: codigo_provincia).cantones.find_by!(nombre: canton)
  end
end

# --- Atenciones y tomas de ejemplo (etapas 1 y 2) ---------------------------
# Solo se crean si no hay ninguna atención (las horas dependen del día del seed). La hora simulada se
# fija en las 14:00 ANTES de crear las atenciones: así su llegada no queda "en el futuro".
# Cada toma pasa por Triage::ValoradorToma, igual que cuando se registra desde la interfaz.
if Atencion.none?
  Configuracion.actual.update!(hora_simulada: catorce)
  valorador = Triage::ValoradorToma.new

  abrir_atencion = lambda do |cedula, motivo, minutos_antes, escala_2: false|
    Atencion.create!(paciente: Paciente.find_by!(cedula: cedula),
                     motivo_consulta: MotivoConsulta.find_by!(nombre: motivo),
                     hora_llegada: catorce - minutos_antes.minutes,
                     usa_escala_spo2_2: escala_2)
  end

  registrar_toma = lambda do |atencion, minutos_despues_de_llegar, signos|
    toma = atencion.tomas.new(signos.merge(registrada_por: enfermero,
                                           tomada_en: atencion.hora_llegada + minutos_despues_de_llegar.minutes))
    valorador.valorar(toma).save!
  end

  signos = ->(fr, spo2, oxigeno, pas, pulso, conciencia, temperatura) do
    { frecuencia_respiratoria: fr, spo2: spo2, con_oxigeno: oxigeno, presion_sistolica: pas,
      pulso: pulso, conciencia: conciencia, temperatura: temperatura }
  end

  # Ocupa a la anestesista (Vera) y al Quirófano 2 hasta las 14:20: un plan confirmado de una
  # atención en curso. Se usa el mismo método que el botón "Confirmar plan".
  miguel = abrir_atencion.call("0902020205", "Fractura expuesta", 70)
  registrar_toma.call(miguel, 5, signos.call(20, 96, false, 118, 98, "A", 37.4))
  asignar = ->(recurso, modalidad = nil) { Triage::Asignacion.new(recurso: recurso, disponible_desde: catorce - 40.minutes, modalidad: modalidad) }
  miguel.confirmar_plan!(
    Triage::PlanTentativo.new(
      atencion: miguel, salida: "esperar", razon: "Seed del Ejemplo 4",
      especialista: asignar.call(medicos.fetch("Cárdenas"), "de_llamada"),
      anestesista: asignar.call(medicos.fetch("Vera"), "presencial"),
      quirofano: asignar.call(quirofanos.fetch("Quirófano 2")),
      inicio: catorce - 40.minutes, fin: catorce + 20.minutes, limite_derivacion_hasta: nil,
      insumos_requeridos: miguel.motivo_consulta.insumos_requeridos, insumos_faltantes: []
    ),
    confirmado_por: usuario_medico
  )

  # Ejemplo 1 (NEWS2 7 → Alto) y paciente 1 del Ejemplo 4: abdomen agudo → Esperar recurso, inicio 14:20.
  jose = abrir_atencion.call("1304567124", "Abdomen agudo", 20)
  registrar_toma.call(jose, 5, signos.call(23, 94, false, 105, 112, "A", 38.4))

  # Ejemplos 2 y 3 (Bajo-medio y después Medio con alerta de deterioro) y paciente 2 del Ejemplo 4:
  # dolor torácico → Llamar especialista (cardióloga de llamada), inicio 14:25.
  ana = abrir_atencion.call("0918765439", "Dolor torácico agudo", 70)
  registrar_toma.call(ana, 10, signos.call(18, 97, false, 88, 80, "A", 36.8))
  registrar_toma.call(ana, 60, signos.call(22, 95, false, 105, 95, "A", 37.0))

  # Signos normales: NEWS2 0 → Bajo. Herida cortante con la emergencióloga libre → Atender ahora.
  luis = abrir_atencion.call("0603456716", "Herida cortante", 30)
  registrar_toma.call(luis, 5, signos.call(16, 98, false, 125, 76, "A", 36.7))

  # Escala 2 de SpO2: 90 % con oxígeno vale 0 (en la escala 1 valdría 3). NEWS2 4 → Bajo.
  # Dolor torácico después de Ana: la cardióloga ya fue convocada para Ana (el más grave gana) y queda en el
  # hospital hasta las 14:55, así que no se la vuelve a llamar → Esperar recurso, inicio 14:55.
  rosa = abrir_atencion.call("1710101013", "Dolor torácico agudo", 25, escala_2: true)
  registrar_toma.call(rosa, 5, signos.call(22, 90, true, 120, 88, "A", 37.2))

  # Recién llegada, todavía sin toma: aparece en "Pendientes de primera toma".
  abrir_atencion.call("1723450985", "Fiebre en menor de 5 años", 8)

  # Atención de ayer ya finalizada: no aparece en la cola y no admite nuevas tomas.
  carmen = abrir_atencion.call("0103030300", "Herida cortante", 26 * 60)
  registrar_toma.call(carmen, 10, signos.call(20, 96, false, 135, 92, "A", 37.5))
  carmen.update!(estado: "finalizada")
end
