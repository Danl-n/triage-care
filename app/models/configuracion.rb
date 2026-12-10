# Configuración del sistema: una sola fila (la garantiza un índice único en PostgreSQL).
class Configuracion < ApplicationRecord
  # La fila única. Se crea la primera vez que se necesita.
  def self.actual
    first_or_create!
  end

  # Hora "actual" del sistema: la simulada si el administrador la definió; si no, la real.
  def self.ahora
    actual.ahora
  end

  def ahora
    reloj.ahora
  end

  # Reloj real o simulado: los dos responden a #ahora (ver app/services/triage/reloj_*.rb).
  def reloj
    hora_simulada? ? Triage::RelojSimulado.new(hora_simulada) : Triage::RelojReal.new
  end

  def hora_simulada?
    hora_simulada.present?
  end
end
