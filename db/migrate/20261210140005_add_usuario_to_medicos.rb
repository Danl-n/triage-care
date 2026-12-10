# Vínculo opcional entre un médico y su cuenta de usuario: así se sabe qué médico confirma un plan.
# El índice único impide que una misma cuenta quede asociada a dos médicos.
class AddUsuarioToMedicos < ActiveRecord::Migration[8.1]
  def change
    add_reference :medicos, :usuario, foreign_key: { to_table: :users }, index: { unique: true }
  end
end
