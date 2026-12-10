class ColaController < ApplicationController
  # La fachada junta las dos etapas: cola priorizada (etapa 1) y plan tentativo de cada atención (etapa 2).
  def index
    @cola = Triage::ColaPlanificada.new(reloj: Configuracion.actual.reloj)
  end
end
