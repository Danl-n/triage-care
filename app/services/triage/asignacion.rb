module Triage
  # Un recurso (médico o quirófano) asignado a un plan, con la hora desde la que estará disponible.
  # modalidad solo aplica a los médicos ("presencial" o "de_llamada"); para un quirófano es nil.
  Asignacion = Data.define(:recurso, :disponible_desde, :modalidad) do
    def de_llamada?
      modalidad == "de_llamada"
    end
  end
end
