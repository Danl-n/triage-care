class ColaController < ApplicationController
  # Orden de gravedad: un número menor va primero.
  ORDEN_NIVEL = { "Alto" => 1, "Medio" => 2, "Bajo-medio" => 3, "Bajo" => 4 }.freeze

  def index
    @cola = Triage::ColaPlanificada.new(reloj: Configuracion.actual.reloj)
    @filas = ordenar(filas_de_ejemplo)
  end

  private
    # Datos fijos en memoria: no se consulta la base.
    def filas_de_ejemplo
      [
        { nivel: "Bajo",  news2: 0, paciente: "0603456716 · Guamán Yépez Luis Alberto", motivo: "Herida cortante",
          llegada: "13:30", excedida: 0,  proxima_toma: "17:35", salida: "esperar", inicio: "14:30" },
        { nivel: "Medio", news2: 5, paciente: "0918765439 · Torres León Ana María", motivo: "Dolor torácico agudo",
          llegada: "12:50", excedida: 55, proxima_toma: "14:50", salida: "esperar", inicio: "14:55" },
        { nivel: "Medio",  news2: 7, paciente: "1304567124 · Zambrano Cedeño José Luis", motivo: "Abdomen agudo",
          llegada: "13:40", excedida: 20, proxima_toma: "14:00", salida: "esperar", inicio: "14:20" },
        { nivel: "Bajo",  news2: 4, paciente: "1710101013 · Pazmiño Vaca Rosa Elena", motivo: "Dolor torácico agudo",
          llegada: "13:35", excedida: 0,  proxima_toma: "17:40", salida: "llamar", inicio: "15:25" }
      ]
    end

    # Mismo criterio que el core: nivel de riesgo → más espera excedida → llegó antes.
    def ordenar(filas)
      filas.sort_by { |fila| [ ORDEN_NIVEL[fila[:nivel]], -fila[:excedida], fila[:llegada] ] }
    end
end
