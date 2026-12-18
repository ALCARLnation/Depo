module Authentication
  extend ActiveSupport::Concern

  included do
    around_action :require_authentication
    helper_method :authenticated?
  end

  class_methods do
    def allow_unauthenticated_access(**options)
      skip_around_action :require_authentication, **options
    end
  end

  private
    def authenticated?
      Current.session.present?
    end

    def require_authentication
      session_id = cookies.signed[:session_id]
      tenant_id = Tenancy::Rls.from_session(session_id)
      return request_authentication unless tenant_id

      Tenancy::Rls.with_tenant(tenant_id) do |tenant|
        Current.session = Session.find_by(id: session_id, tenant_id: tenant.id)
        if Current.session && Current.user&.tenant_id == tenant.id
          yield
        else
          request_authentication
        end
      end
    end

    def request_authentication
      session[:return_to_after_authenticating] = request.url
      redirect_to new_session_path
    end

    def after_authentication_url
      session.delete(:return_to_after_authenticating) || root_url
    end

    def start_new_session_for(user)
      reset_session
      user.sessions.create!(tenant_id: user.tenant_id, user_agent: request.user_agent, ip_address: request.remote_ip).tap do |session|
        Current.session = session
        Current.tenant = user.tenant
        cookies.signed.permanent[:session_id] = { value: session.id, httponly: true, same_site: :lax }
      end
    end

    def terminate_session
      Current.session.destroy
      Current.session = nil
      reset_session
      cookies.delete(:session_id)
    end

    def require_admin!
      return if Current.user&.admin?

      redirect_to root_path, alert: "Admin access required."
    end
end
