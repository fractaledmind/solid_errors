SolidErrors::Engine.routes.draw do
  get "/", to: "errors#index", as: :root

  # Paths and helpers as a namespace :api would give, routed to Remote so an
  # app's "API" acronym doesn't change the controller name.
  scope "api", module: "remote", as: "api", defaults: {format: :json} do
    resources :errors, only: [:index, :show, :update, :destroy]
  end

  resources :errors, only: [:index, :show, :update, :destroy], path: ""
end
