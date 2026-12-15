# frozen_string_literal: true

module Api
  module V1
    class McpController < ActionController::API
      before_action :authenticate_agent_token!

      def create
        unless @tenant.agent_connector_enabled?
          return render json: rpc_error(nil, -32003, "Agent connector disabled for tenant"), status: :forbidden
        end

        Current.tenant = @tenant
        Tenancy::Rls.set_tenant!(@tenant.id)
        payload = parse_rpc_payload
        response_body = AgentConnector::Server.new(token: @token).handle(payload)
        render json: response_body
      ensure
        Tenancy::Rls.clear!
        Current.reset
      end

      private

      def authenticate_agent_token!
        header = request.headers["Authorization"].to_s
        raw = header.delete_prefix("Bearer ").strip
        if raw.blank?
          render json: rpc_error(nil, -32001, "Missing Bearer token"), status: :unauthorized
          return
        end

        @token = AgentToken.unscoped.authenticate(raw)
        unless @token
          render json: rpc_error(nil, -32001, "Invalid or revoked token"), status: :unauthorized
          return
        end

        @tenant = @token.tenant
      end

      def parse_rpc_payload
        if request.raw_post.present?
          JSON.parse(request.raw_post)
        else
          params.to_unsafe_h.slice("jsonrpc", "id", "method", "params")
        end
      end

      def rpc_error(id, code, message)
        { "jsonrpc" => "2.0", "id" => id, "error" => { "code" => code, "message" => message } }
      end
    end
  end
end

