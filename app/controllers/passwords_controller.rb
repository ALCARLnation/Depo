class PasswordsController < ApplicationController
  allow_unauthenticated_access
  around_action :with_reset_tenant, only: %i[ edit update ]
  before_action :set_user_by_token, only: %i[ edit update ]
  rate_limit to: 10, within: 3.minutes, only: :create, with: -> { redirect_to new_password_path, alert: "Try again later." }

  def new
  end

  def create
    tenant_id = Tenancy::Rls.from_slug(params[:tenant_slug])
    if tenant_id
      Tenancy::Rls.with_tenant(tenant_id) do |tenant|
        user = tenant.users.find_by(email_address: params[:email_address])
        PasswordResetJob.perform_later(tenant.id, user.id) if user
      end
    end

    redirect_to new_session_path, notice: "Password reset instructions sent (if user with that email address exists)."
  end

  def edit
  end

  def update
    if @user.update(params.permit(:password, :password_confirmation))
      @user.sessions.destroy_all
      redirect_to new_session_path, notice: "Password has been reset."
    else
      redirect_to edit_password_path(params[:token], tenant_slug: params[:tenant_slug]), alert: "Passwords did not match."
    end
  end

  private
    def with_reset_tenant
      tenant_id = Tenancy::Rls.from_slug(params[:tenant_slug])
      return redirect_to(new_password_path, alert: "Request a new reset link.") unless tenant_id

      Tenancy::Rls.with_tenant(tenant_id) { yield }
    end

    def set_user_by_token
      @user = User.find_by_password_reset_token!(params[:token])
      raise ActiveSupport::MessageVerifier::InvalidSignature unless @user.tenant_id == Current.tenant.id
    rescue ActiveSupport::MessageVerifier::InvalidSignature, ActiveRecord::RecordNotFound
      redirect_to new_password_path, alert: "Password reset link is invalid or has expired."
    end
end
