module Triage
  # Chain of Responsibility: cada regla decide si le corresponde el caso; si no, lo pasa a la
  # siguiente. El ORDEN es la política del hospital y vive en un solo lugar: aquí.
  module ReglasSalida
    def self.cadena
      Derivar.new(AtenderAhora.new(LlamarEspecialista.new(EsperarRecurso.new)))
    end
  end
end
