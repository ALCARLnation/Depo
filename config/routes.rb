# frozen_string_literal: true

Rails.application.routes.draw do
  resource :session
  resources :passwords, param: :token

  resources :kit_revisions, only: %i[ index show ]
  resources :kit_change_proposals, only: %i[ index show new create ] do
    member do
      post :approve
      post :reject
      post :revert
    end
  end

  resources :bids, only: %i[ index show new create ] do
    resources :bid_revisions, only: %i[ show ] do
      member do
        get :summary
        post :freeze
        get :export
        post :import
      end
      resource :grid, only: %i[ show update ], controller: "bids/grid" do
        post :insert_assembly
      end
    end
  end

  get "up" => "rails/health#show", as: :rails_health_check

  root "dashboard#show"
end
