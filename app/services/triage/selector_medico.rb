module Triage
  # Elige, entre los médicos de turno, el que estará disponible primero.
  # En un empate gana el presencial (ya está en el hospital: no hay que llamar a nadie).
  class SelectorMedico
    PRESENCIAL = "presencial"

    def initialize(ahora:)
      @ahora = ahora
    end

    # Devuelve una Asignacion, o nil si no hay ningún médico de turno.
    def elegir(turnos, estado)
      turnos.map { |turno| asignacion_para(turno, estado) }
            .min_by { |asignacion| [ asignacion.disponible_desde, asignacion.modalidad == PRESENCIAL ? 0 : 1 ] }
    end

    private
      def asignacion_para(turno, estado)
        estrategia = FabricaDisponibilidad.para(turno.modalidad)
        ocupado_hasta = estado.medico_ocupado_hasta(turno.medico)

        Asignacion.new(recurso: turno.medico, modalidad: turno.modalidad,
                       disponible_desde: estrategia.disponible_desde(turno, ahora: @ahora, ocupado_hasta: ocupado_hasta),
                       por_convocar: estrategia.por_convocar?(ocupado_hasta: ocupado_hasta))
      end
  end
end
