Rails.application.routes.draw do
  root "pages#home"
  get "dashboard", to: "dashboard#show", as: :dashboard
  get "modules/:type/*fullname", to: "modules#show", as: :module, constraints: { type: /exploit|auxiliary|post|payload|encoder|nop|evasion/ }, format: false
  resources :modules, only: [ :index ]
  resources :runs, only: [ :index, :show, :new, :create ]
  resources :labs do
    collection do
      post :load_repository
    end
    member do
      get :logs
      post :start
      post :prepare
      post :stop
      post :restart
      post :reset
      post :reset_stop
    end
    resources :targets, controller: :lab_targets, only: [ :new, :create, :edit, :update, :destroy ]
  end
  resources :target_scopes, only: [ :index, :new, :create ]
  resource :msf_instance, only: [ :show, :new, :create, :edit, :update ], path: "settings/instance"
  resource :session
  resources :passwords, param: :token
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  # root "posts#index"
end
