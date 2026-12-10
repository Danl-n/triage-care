# Dashboard (página de inicio): resumen de la sala de emergencias con las dos etapas del core.
class DashboardController < ApplicationController
  def index
    @cola = Triage::ColaPlanificada.new(reloj: Configuracion.actual.reloj)
    @niveles = NivelRiesgo.por_prioridad
    @por_nivel = @cola.cola.map(&:nivel_riesgo).tally
    @esperas_excedidas = @cola.cola.select { |atencion| @cola.priorizador.minutos_excedidos(atencion).positive? }
    @deterioros = @cola.cola.select { |atencion| atencion.ultima_toma.alerta_deterioro }
    @derivaciones = @cola.planes.values.select(&:derivar?)
    @en_curso = Atencion.en_atencion.includes(:paciente, plan_atencion: :especialista).order(:hora_llegada)
  end
end
