# frozen_string_literal: true

Rails.application.routes.draw do
  resource :session
  resources :passwords, param: :token

  resources :kit_revisions, only: %i[ index show ]
  resources :audit_events, only: %i[ index show ]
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
        patch :update_summary
        post :freeze
        get :export
        get :export_json
        get :sample_owner_items
        post :import
      end
      resource :grid, only: %i[ show update ], controller: "bids/grid" do
        post :author
        post :insert_assembly
        post :duplicate_activity
      end
      resources :quote_packages, only: %i[ index show new create ] do
        resources :quotes, only: %i[ new create show ] do
          member do
            post :award
            post :reject
            get :download
          end
        end
      end
      resources :proposal_artifacts, only: %i[ index show new create ] do
        member do
          get :download
        end
      end
      resources :estimate_assist_runs, only: %i[ index create ] do
        collection do
          get :sample_rate_sheet
        end
      end
      resources :kit_upgrade_offers, only: %i[ create ]
    end
  end

  resources :estimate_assist_runs, only: %i[ show ] do
    member do
      post :dismiss
      post :apply_suggestion
    end
  end

  resources :kit_upgrade_offers, only: %i[ show ] do
    member do
      post :accept
      post :decline
    end
  end

  resource :agent_connector_settings, only: %i[ show ], controller: "agent_connector_settings" do
    post :enable
    post :disable
    post :create_token
    post :revoke_token
  end

  resource :mfa_enrollment, only: %i[ new create destroy ]
  resource :mfa_challenge, only: %i[ new create ]

  namespace :api do
    namespace :v1 do
      post "mcp", to: "mcp#create"
    end
  end

  resource :workspace_profile, only: %i[ show ] do
    post :command
    post :apply_command
    post :discard_command
    post :rollback
  end

  get "up" => "rails/health#show", as: :rails_health_check

  root "dashboard#show"
end
