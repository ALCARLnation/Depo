# frozen_string_literal: true

class SessionsController < ApplicationController
  allow_unauthenticated_access only: %i[ new create ]
  rate_limit to: 10, within: 3.minutes, only: :create, with: -> { redirect_to new_session_path, alert: "Try again later." }

  def new
    @demo_personas = Demo::SignInPersonas.all
    @demo_tenant_slug = Demo::SignInPersonas.tenant_slug if @demo_personas.any?
    @demo_password = Demo::SignInPersonas.password if @demo_personas.any?
  end

  def create
    tenant_id = Tenancy::Rls.from_slug(params[:tenant_slug])
    if tenant_id
      Tenancy::Rls.with_tenant(tenant_id) do |tenant|
        user = tenant.users.find_by(email_address: params[:email_address].to_s.strip.downcase)
        if user&.authenticate(params[:password])
          destination = after_authentication_url
          start_new_session_for user
          redirect_to destination
        end
      end
    end
    redirect_to new_session_path, alert: "Try another company, email address, or password." unless performed?
  end

  def destroy
    terminate_session
    redirect_to new_session_path, status: :see_other
  end
end
