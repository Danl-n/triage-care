module Triage
  # Recorre la cola de la etapa 1 EN ORDEN (el más grave primero) y planifica cada atención.
  # Después de cada plan reserva sus recursos en memoria, así el siguiente paciente los ve ocupados:
  # el más grave gana. Una derivación no reserva nada, porque el paciente se va a otro hospital.
  class AsignadorRecursos
    def initialize(reloj:, planificador: PlanificadorAtencion.new(reloj: reloj))
      @planificador = planificador
    end

    # cola: atenciones ya ordenadas (Triage::PriorizadorCola). estado: un EstadoRecursos.
    # Devuelve un PlanTentativo por atención, en el mismo orden.
    def asignar(cola, estado)
      cola.map do |atencion|
        @planificador.planificar(atencion, estado).tap do |plan|
          estado.reservar(plan) unless plan.derivar?
        end
      end
    end
  end
end
