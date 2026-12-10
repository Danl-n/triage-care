module Triage
  # Reloj detenido en una hora fija: sirve para reproducir escenarios (el Ejemplo 4 a las 14:00)
  # desde la interfaz y para que las pruebas no dependan de la hora en que se ejecutan.
  class RelojSimulado
    def initialize(hora)
      @hora = hora
    end

    def ahora
      @hora
    end
  end
end
