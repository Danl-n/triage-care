module Triage
  # Arma el plan tentativo de UNA atención con los recursos que hay en el estado:
  #   1. Especialista de la especialidad del motivo; anestesista y quirófano solo si el motivo los requiere.
  #   2. Inicio = el más tardío de los recursos asignados; fin = inicio + duración del motivo.
  #   3. Insumos: los que no alcanzan.
  #   4. La salida la decide la cadena de reglas (Chain of Responsibility).
  class PlanificadorAtencion
    def initialize(reloj:, cadena: ReglasSalida.cadena)
      @reloj = reloj
      @cadena = cadena
    end

    def planificar(atencion, estado)
      ahora = @reloj.ahora
      motivo = atencion.motivo_consulta
      limite = atencion.nivel_riesgo.limite_derivacion_minutos

      especialista = SelectorMedico.new(ahora: ahora).elegir(estado.turnos_de_especialidad(motivo.especialidad_id), estado)
      anestesista = SelectorMedico.new(ahora: ahora).elegir(estado.turnos_de_anestesia, estado) if motivo.requiere_anestesista
      quirofano = SelectorQuirofano.new(ahora: ahora).elegir(estado.quirofanos, estado) if motivo.requiere_quirofano

      faltantes = recursos_faltantes(motivo, especialista, anestesista, quirofano)
      inicio = faltantes.empty? ? [ especialista, anestesista, quirofano ].compact.map(&:disponible_desde).max : nil
      insumos_faltantes = estado.insumos_faltantes(motivo.insumos_requeridos)

      decision = @cadena.resolver(ContextoSalida.new(
        ahora: ahora, especialista: especialista, recursos_faltantes: faltantes,
        insumos_faltantes: insumos_faltantes, inicio: inicio, limite_derivacion_minutos: limite
      ))

      PlanTentativo.new(
        atencion: atencion, salida: decision.salida, razon: decision.razon,
        especialista: especialista, anestesista: anestesista, quirofano: quirofano,
        inicio: inicio, fin: inicio && inicio + motivo.duracion_estimada_minutos.minutes,
        limite_derivacion_hasta: ahora + limite.minutes,
        insumos_requeridos: motivo.insumos_requeridos, insumos_faltantes: insumos_faltantes
      )
    end

    private
      def recursos_faltantes(motivo, especialista, anestesista, quirofano)
        faltantes = []
        faltantes << "especialista de #{motivo.especialidad.nombre} en turno" if especialista.nil?
        faltantes << "anestesista en turno" if motivo.requiere_anestesista && anestesista.nil?
        faltantes << "quirófano operativo" if motivo.requiere_quirofano && quirofano.nil?
        faltantes
      end
  end
end
