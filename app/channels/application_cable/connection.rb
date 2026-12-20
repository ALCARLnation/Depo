module ApplicationCable
  class Connection < ActionCable::Connection::Base
    identified_by :current_user

    def connect
      set_current_user || reject_unauthorized_connection
    end

    private
      def set_current_user
        id = cookies.signed[:session_id]
        tenant_id = Tenancy::Rls.from_session(id)
        return unless tenant_id

        Tenancy::Rls.with_tenant(tenant_id) do |tenant|
          user = Session.find_by(id: id, tenant_id: tenant.id)&.user
          self.current_user = user if user&.tenant_id == tenant.id
        end
      end
  end
end
