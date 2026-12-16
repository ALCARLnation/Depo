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
    tenant = Tenant.find_by(slug: params[:tenant_slug].to_s.strip.downcase)
    user = tenant && User.unscoped.find_by(tenant_id: tenant.id, email_address: params[:email_address].to_s.strip.downcase)

    if user&.authenticate(params[:password])
      start_new_session_for user
      redirect_to after_authentication_url
    else
      redirect_to new_session_path, alert: "Try another company, email address, or password."
    end
  end

  def destroy
    terminate_session
    redirect_to new_session_path, status: :see_other
  end
end
