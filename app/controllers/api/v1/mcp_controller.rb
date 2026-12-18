# frozen_string_literal: true

module Api
  module V1
    class McpController < ActionController::API
      around_action :authenticate_agent_token!

      def create
        unless @tenant.agent_connector_enabled?
          return render json: rpc_error(nil, -32003, "Agent connector disabled for tenant"), status: :forbidden
        end

        payload = parse_rpc_payload
        response_body = AgentConnector::Server.new(token: @token).handle(payload)
        render json: response_body
      rescue JSON::ParserError
        render json: rpc_error(nil, -32700, "Invalid JSON"), status: :bad_request
      end

      private

      def authenticate_agent_token!
        header = request.headers["Authorization"].to_s
        raw = header[/\ABearer ([^\s]+)\z/i, 1]
        tenant_id = Tenancy::Rls.from_token(raw)
        return unauthorized_token unless tenant_id

        Tenancy::Rls.with_tenant(tenant_id) do |tenant|
          @tenant = tenant
          @token = AgentToken.authenticate(raw)
          @token ? yield : unauthorized_token
        end
      end

      def unauthorized_token
        render json: rpc_error(nil, -32001, "Invalid or revoked token"), status: :unauthorized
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
