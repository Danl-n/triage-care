Rails.application.routes.draw do
  resource :session, only: %i[ new create destroy ]

  root "dashboard#index"

  # Usuarios, roles y permisos (solo el administrador). El modelo es User; la URL, /usuarios.
  resources :users, path: "usuarios"
  resources :roles, only: %i[ index ]

  # Triaje (etapa 1 del core)
  get "cola", to: "cola#index", as: :cola
  # Las tomas cuelgan de su atención (/atenciones/:atencion_id/tomas) y no se editan ni se borran.
  resources :atenciones do
    resources :tomas, only: %i[ new create show ]
    # Etapa 2: el plan (ver el tentativo y confirmarlo), la derivación y el cierre.
    resource :plan, only: %i[ show create ], controller: "planes"
    resource :derivacion, only: %i[ new create ], controller: "derivaciones"
    resource :cierre, only: %i[ create ]
  end

  # Ubicación (dropdown dependiente Provincia → Cantón)
  resources :provincias do
    get :cantones, on: :member
  end
  resources :cantones
  resources :pacientes

  # Personal médico (dropdown dependiente Especialidad → Médico)
  resources :especialidades do
    get :medicos, on: :member
  end
  resources :medicos
  resources :turnos

  # Recursos
  resources :quirofanos
  resources :insumos
  resources :motivos_consulta

  # Derivación
  resources :tipos_red do
    get :hospitales, on: :member
  end
  resources :hospitales_referencia

  # Los 4 niveles se crean por seed: solo se consultan y se editan.
  resources :niveles_riesgo, only: %i[ index show edit update ]
  # Configuración del sistema (fila única): la hora simulada se edita desde la pantalla de niveles.
  resource :configuracion, only: %i[ update ]

  get "up" => "rails/health#show", as: :rails_health_check
end
