module Triage
  # Un recurso (médico o quirófano) asignado a un plan, con la hora desde la que estará disponible.
  # modalidad solo aplica a los médicos ("presencial" o "de_llamada"); para un quirófano es nil.
  # por_convocar es true solo si hay que llamar al médico para que venga al hospital; por defecto, false.
  Asignacion = Data.define(:recurso, :disponible_desde, :modalidad, :por_convocar) do
    def initialize(recurso:, disponible_desde:, modalidad:, por_convocar: false)
      super(recurso:, disponible_desde:, modalidad:, por_convocar:)
    end

    def de_llamada?
      modalidad == "de_llamada"
    end

    def por_convocar?
      por_convocar
    end
  end
end
