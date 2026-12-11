# TriageCare — Core MVC completo (valoración clínica y asignación de recursos)

Aplicación web MVC en **Ruby on Rails 8.1** para la sala de emergencias de un hospital genérico.
Incluye el **módulo de administración** (tag `v1.0-admin`), la **etapa 1 del core** (tag `v1.1-etapa1`:
NEWS2, nivel de riesgo y cola priorizada) y la **etapa 2**: asignación de recursos, plan de atención,
derivación, **roles y permisos**, **hora simulada**, **dashboard** e interfaz con CSS propio.

🌐 **Producción:** https://triage-care-j3yl.onrender.com
*(plan gratuito de Render: la primera visita después de un rato de inactividad tarda alrededor de un minuto en responder)*

---

## 1. ¿Qué es TriageCare?

El core del sistema tiene dos etapas:

1. **Valoración clínica** *(ver sección 5)*: con los signos vitales calcula el puntaje **NEWS2**, asigna un **nivel de riesgo**
   (Alto, Medio, Bajo-medio, Bajo) y arma una **cola priorizada**.
2. **Asignación de recursos:** según el **motivo de consulta**, busca un especialista de turno (presencial o de
   llamada), un anestesista, un quirófano y los insumos, y propone un plan: *atender ahora*, *esperar recurso*,
   *llamar especialista* o *recomendar derivación* *(ver sección 6)*.

El módulo de administración gestiona **todos los datos que esas dos etapas necesitan**.

## 2. Requisitos de la entrega y cómo se cumplen

| Requisito | Implementación |
|---|---|
| Validación back-end de un dato sensible antes de guardar | **Cédula ecuatoriana** con un validador propio y reutilizable: [`app/validators/cedula_ecuatoriana_validator.rb`](app/validators/cedula_ecuatoriana_validator.rb). Se usa en `Paciente` y en `Medico`. Pruebas unitarias en [`test/validators/`](test/validators/cedula_ecuatoriana_validator_test.rb). |
| Claves foráneas solo con dropdowns | Todas las FK se eligen con `<select>` (`collection_select`); nunca se escribe un ID. |
| Dropdowns dependientes | **Provincia → Cantón** (Paciente) y **Especialidad → Médico** (Turno), con un único controlador Stimulus reutilizable: [`dependent_select_controller.js`](app/javascript/controllers/dependent_select_controller.js). |
| El back-end verifica que el hijo pertenece al padre | `Paciente#canton_pertenece_a_la_provincia` y `Turno#medico_pertenece_a_la_especialidad`. Hay pruebas que envían datos manipulados y comprueban que se rechazan. |
| Git, README y despliegue | Este repositorio, este archivo y Render con PostgreSQL. |
| Login | Generador de autenticación nativo de Rails 8 (`has_secure_password` + bcrypt). Todas las rutas están protegidas por defecto. |
| Roles y permisos | Usuario → rol → permisos en la base de datos, más permisos especiales por usuario (sección 7). |

## 3. Funcionalidades

CRUD de:

| Grupo | Entidades |
|---|---|
| Ubicación | Provincia, Cantón |
| Pacientes | Paciente (cédula, nombres, apellidos, fecha de nacimiento, sexo, cantón) |
| Personal | Especialidad, Médico, Turno (inicio, fin, modalidad presencial o de llamada, tiempo de llegada) |
| Recursos | Quirófano (disponible, ocupado o en mantenimiento), Insumo (unidad, stock), Motivo de consulta (especialidad, requiere quirófano o anestesista, duración e **insumos requeridos con cantidad**) |
| Derivación | Tipo de red, Hospital de referencia |
| Riesgo | Nivel de riesgo: los 4 niveles se cargan por seed y **solo se editan** la espera máxima, la frecuencia de toma de signos y el límite de derivación |
| Triaje (etapa 1) | Atención (CRUD), Toma de signos (registrar y consultar) y **cola priorizada** |
| Etapa 2 | **Plan de atención** (tentativo, confirmar), **derivación**, **cierre**, **dashboard** y **hora simulada** |
| Seguridad | Usuarios (CRUD con rol y permisos especiales) y matriz de roles y permisos |

### Reglas de negocio validadas en el back-end
- **Cédula:** 10 dígitos; provincia de 01 a 24 o 30; tercer dígito menor que 6; dígito verificador con módulo 10; sin duplicados.
- **Paciente:** el cantón pertenece a la provincia elegida; la fecha de nacimiento no puede ser futura.
- **Turno:** el médico pertenece a la especialidad elegida; el fin es posterior al inicio; un turno presencial tiene
  tiempo de llegada 0 y uno de llamada, mayor que 0; un médico no puede tener dos turnos que se crucen.
- **Motivo de consulta:** cantidades positivas y sin insumos repetidos.
- **Integridad:** no se puede eliminar un registro del que dependen otros (por ejemplo, una provincia con cantones).

Cada regla existe en **dos capas** (defensa en profundidad): validaciones del **modelo**, que dan mensajes
claros al usuario, y restricciones de **PostgreSQL** (`NOT NULL`, índices únicos, claves foráneas y `CHECK`),
que protegen los datos aunque alguien se salte el modelo.

## 4. Algoritmo de validación de la cédula

```
Cédula:        1  7  1  0  0  3  4  0  6 | 5   ← el décimo dígito es el verificador
Coeficientes:  2  1  2  1  2  1  2  1  2
Productos:     2  7  2  0  0  3  8  0 12
Si > 9, −9:    2  7  2  0  0  3  8  0  3   → suma = 25
Verificador:   (10 − 25 mod 10) mod 10 = 5  ✔ coincide
```

Uso en cualquier modelo: `validates :cedula, cedula_ecuatoriana: true`.
Cada regla incumplida produce su propio mensaje en español (configurado en `config/locales/es.yml`).

## 5. Etapa 1 del core: valoración clínica

### Flujo
1. **Atención:** se registra la llegada de un paciente con su motivo de consulta (dropdowns). Estados:
   *en espera*, *en atención*, *finalizada* y *derivada*. **Un paciente solo puede tener una atención abierta**
   (en espera o en atención): lo valida el modelo y lo garantiza un **índice único parcial** en PostgreSQL.
2. **Toma de signos:** FR, SpO2, oxígeno suplementario, presión sistólica, pulso, conciencia (ACVPU) y temperatura,
   con quién la registró y la hora. Rangos validados en el back-end (y con `CHECK` en la base):
   FR 0–80 · SpO2 50–100 · PAS 40–300 · pulso 20–250 · temperatura 30,0–45,0. Una atención finalizada o derivada
   no admite tomas. Las tomas **no se editan ni se borran** (registro clínico): una corrección es una toma nueva.
3. **Valoración:** al guardar la toma se calculan y **guardan en la misma fila** el puntaje de cada parámetro,
   el total, si algún parámetro vale 3, el nivel de riesgo, la espera máxima, la próxima toma y la alerta de deterioro.
4. **Cola priorizada:** atenciones en espera ordenadas por **prioridad del nivel** (Alto primero), luego por
   **minutos de espera excedida** (de mayor a menor) y luego por **hora de llegada**. Las que aún no tienen toma
   se muestran aparte, como *pendientes de primera toma*.

### Tabla NEWS2 (límites inclusivos)

| Parámetro | 3 | 2 | 1 | 0 | 1 | 2 | 3 |
|---|---|---|---|---|---|---|---|
| FR (rpm) | ≤ 8 | | 9–11 | 12–20 | | 21–24 | ≥ 25 |
| SpO2 escala 1 (%) | ≤ 91 | 92–93 | 94–95 | ≥ 96 | | | |
| SpO2 escala 2 (%) | ≤ 83 | 84–85 | 86–87 | 88–92 o ≥ 93 con aire | 93–94 con O2 | 95–96 con O2 | ≥ 97 con O2 |
| Oxígeno | | oxígeno | | aire | | | |
| PAS (mmHg) | ≤ 90 | 91–100 | 101–110 | 111–219 | | | ≥ 220 |
| Pulso (lpm) | ≤ 40 | | 41–50 | 51–90 | 91–110 | 111–130 | ≥ 131 |
| Conciencia | | | | A | | | C, V, P o U |
| Temperatura (°C) | ≤ 35,0 | | 35,1–36,0 | 36,1–38,0 | 38,1–39,0 | ≥ 39,1 | |

**Nivel de riesgo** (vale la primera condición que se cumpla): total ≥ 7 → **Alto** · total 5–6 → **Medio** ·
algún parámetro con 3 → **Bajo-medio** · cualquier otro caso → **Bajo**. Se usan los 4 niveles del seed, con sus
tiempos editables desde el admin.

**Tiempos y alertas:** `espera_maxima_hasta` = hora de llegada + espera máxima del nivel ·
`proxima_toma` = hora de la toma + frecuencia del nivel · **alerta de deterioro** si el total sube 2 o más puntos
frente a la toma anterior de la misma atención.

| Ejemplo | Signos | Resultado |
|---|---|---|
| 1 | FR 23, SpO2 94, aire, PAS 105, pulso 112, A, 38,4 °C | 2+1+0+1+2+0+1 = **7 → Alto** |
| 2 | FR 18, SpO2 97, aire, PAS 88, pulso 80, A, 36,8 °C | **3 → Bajo-medio** (la PAS vale 3) |
| 3 | Segunda toma con total 5 después del ejemplo 2 | **Medio y alerta de deterioro** (+2) |

### Arquitectura del core

La lógica vive en **objetos de Ruby puro** en [`app/services/triage/`](app/services/triage/), sin depender de
controladores ni vistas, y se prueba sin interfaz:

```
TomasController#create ── solo orquesta: arma la toma, valora, guarda y redirige
        │
        ▼
Triage::ValoradorToma  (Facade)
   ├── FabricaPuntuadorSpo2.para(escala_2:)   (Factory) ──► PuntuadorSpo2EscalaUno | PuntuadorSpo2EscalaDos  (Strategy)
   ├── CalculadoraNews2.new(puntuador_spo2:).calcular(toma) ──► ResultadoNews2 (valor inmutable: puntajes, total)
   ├── ClasificadorRiesgo#clasificar(resultado) ──► "Alto" | "Medio" | "Bajo-medio" | "Bajo"
   └── nivel de riesgo (BD) ──► espera máxima, próxima toma y alerta de deterioro

ColaController#index ──► Triage::PriorizadorCola.new(ahora:).ordenar(atenciones)
```

- **SRP:** cada clase tiene una sola razón de cambio (las tablas NEWS2, el criterio de riesgo, el orden de la cola...).
- **Abierto/cerrado + Strategy:** una nueva escala de SpO2 es una clase nueva más una línea en la fábrica; la
  calculadora no cambia.
- **Liskov:** las dos escalas tienen la misma interfaz `puntuar(spo2, con_oxigeno:)` y son intercambiables.
- **Inversión de dependencias:** la calculadora recibe la escala por el constructor; el priorizador recibe la hora
  actual. Por eso las pruebas usan objetos `Data` en lugar de registros de la base.

## 6. Etapa 2 del core: asignación de recursos

### Flujo
1. Para cada atención de la cola (en el orden de la etapa 1) se calcula un **plan tentativo**. Los planes
   tentativos **no se guardan**: se recalculan cada vez que se abre la cola, el dashboard o el plan.
2. **Especialista** de la especialidad del motivo, con turno vigente. Su disponibilidad depende de la modalidad:
   *presencial* = desde ahora o desde el fin de su ocupación; *de llamada* sin ocupar = ahora + tiempo de llegada
   (si está ocupado, ya está en el hospital: desde el fin de su ocupación). Gana el que esté disponible primero y,
   en un empate, el presencial.
3. **Anestesista** (especialidad *Anestesiología*) y **quirófano** solo si el motivo los requiere. Los quirófanos
   en mantenimiento se descartan. **Insumos:** stock disponible − reservado ≥ cantidad requerida.
4. **Inicio estimado** = el más tardío entre especialista, anestesista y quirófano; **fin** = inicio + duración.
5. **Salida** (Chain of Responsibility, en este orden): **Derivar** (falta un recurso requerido, faltan insumos o
   el tiempo hasta el inicio supera el límite de derivación del nivel) → **Atender ahora** (inicio = ahora) →
   **Llamar especialista** (el elegido está de llamada y hay que convocarlo: su disponibilidad es ahora + tiempo
   de llegada) → **Esperar recurso** (incluye al especialista de llamada que ya está en el hospital por otro plan).
6. Después de cada plan, sus recursos se **reservan en memoria**: el siguiente paciente los ve ocupados
   (**el más grave gana**). Una derivación no reserva nada.
7. El médico **confirma** el plan (se guarda en `planes_atencion`, se reservan los insumos y la atención pasa a
   *en atención*), **deriva** (dropdown dependiente Tipo de red → Hospital y motivo obligatorio) o **cierra** la
   atención (pasa a *finalizada*, se liberan médico y quirófano y los insumos reservados se descuentan del stock).

La **ocupación** de médicos y quirófanos no se guarda: se deduce de los planes confirmados de las atenciones
*en atención*. El estado manual del quirófano solo se usa para *en mantenimiento*.

### Hora simulada
El administrador puede fijar la hora del sistema en la pantalla de **Niveles de riesgo**. Con hora simulada, la cola,
los planes, el dashboard, la hora de llegada y la hora de las tomas usan esa hora; el pie de cada página indica si
es real o simulada. Los seeds la fijan en las **14:00** del día del deploy para reproducir el Ejemplo 4.

### Ejemplo 4 (seeds y pruebas)
A las 14:00: cirujano general presencial libre, anestesista presencial ocupada hasta las 14:20 (por otra atención
en curso), quirófano libre y cardióloga solo de llamada (25 min).

| Paciente | Nivel | Motivo | Resultado |
|---|---|---|---|
| 1 | Alto (límite 30 min) | Abdomen agudo, 90 min, quirófano y anestesista | **Esperar recurso**, inicio 14:20 |
| 2 | Medio (límite 60 min) | Dolor torácico, 30 min | **Llamar especialista**, inicio 14:25 |
| Rosa (seeds) | Bajo (límite 240 min) | Dolor torácico, 30 min | **Esperar recurso**, inicio 14:55 (la cardióloga ya fue convocada para el paciente 2) |
| 1 (variante) | Alto | Anestesista ocupada hasta las 14:45 | **Derivar** (45 min supera el límite de 30) |

### Arquitectura de la etapa 2

```
ColaController / DashboardController / PlanesController
        │
        ▼
Triage::ColaPlanificada  (Facade: etapa 1 + etapa 2)
   ├── PriorizadorCola (etapa 1)
   ├── CargadorEstadoRecursos ──► EstadoRecursos   (la única pieza que lee la base)
   └── AsignadorRecursos.new(reloj:)  ── recorre la cola y reserva en memoria
          └── PlanificadorAtencion
                ├── SelectorMedico ── FabricaDisponibilidad.para(modalidad)   (Factory)
                │                        ├── DisponibilidadPresencial         (Strategy)
                │                        └── DisponibilidadDeLlamada          (Strategy)
                ├── SelectorQuirofano
                └── ReglasSalida.cadena: Derivar → AtenderAhora → LlamarEspecialista → EsperarRecurso
                                                                       (Chain of Responsibility)
Reloj: Configuracion#reloj ──► RelojReal | RelojSimulado   (misma interfaz #ahora: DIP + duck typing)
```

- **Strategy + Factory:** una modalidad de turno nueva es una clase nueva y una línea en la fábrica.
- **Chain of Responsibility:** el orden de las reglas es la política del hospital y vive en un solo método.
- **Inversión de dependencias:** el reloj se inyecta; las pruebas usan `RelojSimulado` y objetos `Data`.
- Las transiciones (confirmar, derivar, cerrar) son métodos de `Atencion` dentro de **transacciones**; las
  reservas usan `update_counters` (suma en SQL) y un `CHECK` impide reservar más de lo disponible.

## 7. Roles y permisos

Usuario → **rol** → **permisos** (código `recurso:accion`), más **permisos especiales** por usuario. La matriz vive en
[`db/seeds/roles_permisos.yml`](db/seeds/roles_permisos.yml), que leen tanto los seeds como los fixtures de las pruebas.

| Recurso | Administrador | Enfermero | Médico |
|---|---|---|---|
| Usuarios y permisos | gestiona | — | — |
| Catálogos, hospitales, niveles de riesgo, turnos, quirófanos, insumos, hora simulada | gestiona | lee | lee |
| Motivos de consulta | lee | lee | lee (*gestiona con el permiso especial* `motivos_consulta:gestionar`) |
| Pacientes | lee | crea y edita | lee |
| Atenciones | lee | crea y corrige | confirma planes, deriva y cierra |
| Tomas de signos | consulta | registra | registra |
| Cola, dashboard y planes | consulta | consulta | consulta |

- **Back-end:** el concern [`Autorizacion`](app/controllers/concerns/autorizacion.rb) agrega
  `requiere_permiso "pacientes:crear", only: %i[ new create ]` a cada controlador. Sin permiso: redirección con
  un mensaje en HTML y **403** en JSON.
- **Front-end:** el helper `puede?("recurso:accion")` solo **oculta** menús y botones; la seguridad está en el back-end.
- Un **médico** puede vincularse a su usuario: así se sabe qué médico confirmó cada plan.

### Usuarios de prueba (creados por los seeds)

| Rol | Correo | Contraseña |
|---|---|---|
| Administrador | `admin@triagecare.ec` | variable `TRIAGE_CARE_ADMIN_PASSWORD` |
| Enfermero | `enfermero@triagecare.ec` | variable `TRIAGE_CARE_DEMO_PASSWORD` |
| Médico (Carlos Mendoza, cirujano) | `medico@triagecare.ec` | variable `TRIAGE_CARE_DEMO_PASSWORD` |
| Médico coordinador (Andrea Paredes, permiso especial de motivos) | `coordinador@triagecare.ec` | variable `TRIAGE_CARE_DEMO_PASSWORD` |

Las contraseñas no están en el repositorio: se leen del entorno al ejecutar los seeds.

## 8. Arquitectura y decisiones

- **MVC de Rails:** los modelos tienen las reglas de negocio; los controladores solo coordinan
  (patrón de 7 acciones REST, *strong parameters* con `params.expect`); las vistas solo muestran.
- **Modelos en español** con plurales irregulares declarados en [`config/initializers/inflections.rb`](config/initializers/inflections.rb)
  (`provincias`, `cantones`, `especialidades`, `motivos_consulta`, `niveles_riesgo`...).
- **Dropdowns dependientes:** cada padre expone un endpoint JSON (`GET /provincias/:id/cantones` y
  `GET /especialidades/:id/medicos`). El controlador Stimulus recibe la URL por atributos `data-*`, así que la
  misma pieza sirve para cualquier jerarquía (principio abierto/cerrado).
- **Atributos virtuales** (`provincia_id` en Paciente, `especialidad_id` en Turno): viajan en el formulario para
  armar el dropdown y para la verificación en el back-end, pero no se guardan, porque se deducen del hijo (normalización).
- **Interfaz en español** con `rails-i18n` y zona horaria `America/Guayaquil`.
- **Seguridad:** autenticación con bcrypt, secretos solo en variables de entorno, *rate limit* en el login,
  `force_ssl` en producción, autorización por permisos en cada controlador. Brakeman: 0 advertencias.
- **Interfaz:** CSS propio sin librerías, con metodología **BEM**, variables CSS, **Grid** para el layout general,
  **Flexbox** dentro de los componentes, una media query para pantallas pequeñas y colores por nivel de riesgo
  (Alto rojo, Medio naranja, Bajo-medio amarillo, Bajo verde).

### Modelo de datos

```
Provincia 1──* Canton 1──* Paciente 1──* Atencion *──1 MotivoConsulta
                                          Atencion 1──* Toma *──1 NivelRiesgo
                                          Toma *──1 User (registrada_por)
                                          Atencion 1──1 PlanAtencion ──* ReservaInsumo *──1 Insumo
                                          PlanAtencion *──1 Medico (especialista y anestesista)
                                          PlanAtencion *──1 Quirofano · *──1 HospitalReferencia (destino)
                                          PlanAtencion *──1 User (confirmado_por)
Especialidad 1──* Medico 1──* Turno       Medico 0..1──1 User (usuario)
Especialidad 1──* MotivoConsulta *──* Insumo   (a través de InsumoRequerido con cantidad)
TipoRed 1──* HospitalReferencia
Rol 1──* User *──* Permiso (permisos especiales, UsuarioPermiso)    Rol *──* Permiso (RolPermiso)
User 1──* Session    Configuracion (fila única: hora_simulada)
```

## 9. Instalación local

**Requisitos:** Ruby 3.4.13 o superior, PostgreSQL 16 o superior y Git.

```bash
git clone https://github.com/Danl-n/triage-care.git
cd triage-care
bundle install
```

Variables de entorno (no se guardan en el repositorio):

| Variable | Uso |
|---|---|
| `TRIAGE_CARE_DB_PASSWORD` | Contraseña del usuario `postgres` local |
| `TRIAGE_CARE_ADMIN_PASSWORD` | Contraseña del administrador que crean los seeds |
| `TRIAGE_CARE_DEMO_PASSWORD` | Contraseña de los usuarios de prueba (enfermero, médico y coordinador) |
| `TRIAGE_CARE_ADMIN_EMAIL` | *(opcional)* correo del administrador; por defecto `admin@triagecare.ec` |

```bash
bin/rails db:create db:migrate db:seed
bin/rails server
```

Abrir http://localhost:3000 e ingresar con cualquiera de los usuarios de prueba (sección 7).
Para volver a cargar el escenario del Ejemplo 4 en una base local existente: `bin/rails db:reset`
(**borra** los datos locales y vuelve a ejecutar los seeds).

### Particularidades de Windows
- Después de cada migración, ejecutar también `bin/rails db:test:prepare`: en Windows, Rails no prepara
  automáticamente la base de pruebas.
- En PowerShell, una variable para la terminal actual se define así: `$env:TRIAGE_CARE_ADMIN_PASSWORD = "..."`.

## 10. Pruebas

```bash
bin/rails db:test:prepare
bin/rails test
```

**266 pruebas (Minitest):**
- Validador de cédula: casos válidos, código 30, formato, provincia, tercer dígito y verificador.
- Modelos: Paciente, Turno, Provincia, Cantón, Motivo de consulta, Usuario (permisos del rol y especiales),
  Atención, Toma, **Configuración** (fila única y hora simulada), **Insumo** (stock reservado) y **PlanAtencion**
  (datos según la salida, hospital de la red elegida y CHECK en la base).
- **Servicios del core** ([`test/services/triage/`](test/services/triage/)): etapa 1 (tablas NEWS2, escalas,
  clasificador, priorizador y ejemplos 1 a 3) y etapa 2 (relojes, disponibilidad por modalidad, selectores,
  estado de recursos, cada regla de la cadena y su orden, planificador, asignador con el **Ejemplo 4, su variante y el caso de Rosa**,
  "el más grave gana" y el cargador desde la base).
- **Autorización:** acceso permitido y denegado por rol en los controladores principales, 403 en JSON y botones
  ocultos en las vistas.
- **Integración del flujo del médico** ([`test/integration/flujo_medico_test.rb`](test/integration/flujo_medico_test.rb)):
  confirmar, reservar insumos, ocupar al especialista, cerrar, derivar con el dropdown dependiente y permisos.
- Controladores: CRUD de cada entidad, endpoints JSON, formularios manipulados, cola, dashboard y usuarios.

La lógica del core se desarrolló con **TDD**: en el historial, cada commit `test(triage): ... (en rojo)` va seguido
del commit `feat(triage): ...` que pone las pruebas en verde (etapa 1: `05f3ad0` → `cb2cc0c`; etapa 2: `ce0b921` → `2195049`). Los ajustes posteriores
siguen el mismo ciclo con un commit `fix(triage): ...` (regla de *Llamar especialista*: `69fa556` → el `fix(triage)` que le sigue).

Calidad: `bin/rubocop` (sin observaciones) y `bin/brakeman` (sin advertencias).

## 11. Despliegue en Render

1. Crear una base **PostgreSQL** (plan gratuito) y copiar su *Internal Database URL*.
2. Crear un **Web Service** desde este repositorio, en la misma región que la base:
   - Build Command: `./bin/render-build.sh` (instala gemas, compila assets, migra y ejecuta los seeds)
   - Start Command: `bundle exec puma -C config/puma.rb`
3. Variables de entorno: `RAILS_ENV=production`, `DATABASE_URL`, `RAILS_MASTER_KEY` (contenido de
   `config/master.key`), `TRIAGE_CARE_ADMIN_PASSWORD`, `TRIAGE_CARE_DEMO_PASSWORD` y `WEB_CONCURRENCY=0` (un solo proceso; el plan gratuito
   tiene 512 MB de RAM).

Los seeds son **idempotentes** (`find_or_create_by!`), por eso es seguro ejecutarlos en cada deploy.
La base gratuita de Render vence a los 30 días: para recrearla basta con una base nueva y un nuevo deploy.

Los seeds también crean el **escenario de demostración** (los ejemplos 1 a 4, la escala 2 de SpO2, una atención
en curso, una sin toma y una finalizada) y fijan la **hora simulada** en las 14:00 del día del deploy, pero solo si
todavía no hay atenciones. Para volver a la hora real: *Niveles de riesgo → Usar la hora real*.

## 12. Fuera del alcance de esta entrega

API JSON y React (proyecto integrador), notificaciones, inventario completo, programación de cirugías y activar la
escala 2 de SpO2 desde la interfaz (por ahora se fija en la atención por seed o consola).
