class UsuarioPermiso < ApplicationRecord
  belongs_to :user
  belongs_to :permiso

  validates :permiso_id, uniqueness: { scope: :user_id }
end
