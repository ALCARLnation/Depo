# frozen_string_literal: true

module AgentConnector
  # Thin MCP JSON-RPC 2.0 handler. Propose-only writes; never mutates published kits / submitted bids.
  class Server
    PROTOCOL_VERSION = "2024-11-05"
    TOOLS = [
      { name: "get_kit_summary", description: "Summarize the tenant published kit HEAD", inputSchema: { type: "object", properties: {} } },
      { name: "search_past_bids", description: "Search past bids in this tenant", inputSchema: { type: "object", properties: { query: { type: "string" } }, required: [ "query" ] } },
      { name: "get_bid_structure", description: "Return bid revision item/activity outline", inputSchema: { type: "object", properties: { bid_revision_id: { type: "integer" } }, required: [ "bid_revision_id" ] } },
      { name: "run_calc_preview", description: "Dry-run Calc::Engine recalculation (rolled back)", inputSchema: { type: "object", properties: { bid_revision_id: { type: "integer" } }, required: [ "bid_revision_id" ] } },
      { name: "propose_kit_diff", description: "Open a KitChangeProposal (never auto-publishes)", inputSchema: { type: "object", properties: { title: { type: "string" }, rationale: { type: "string" }, diff_set: { type: "array" } }, required: [ "title", "rationale", "diff_set" ] } },
      { name: "create_estimate_assist_suggestions", description: "Create a reviewable EstimateAssistRun", inputSchema: { type: "object", properties: { bid_revision_id: { type: "integer" }, run_type: { type: "string" }, input: { type: "object" } }, required: [ "bid_revision_id", "run_type" ] } },
      { name: "propose_workspace_patch", description: "Preview a WorkspaceProfile JSON Patch (does not apply)", inputSchema: { type: "object", properties: { patches: { type: "array" }, command: { type: "string" } } } }
    ].freeze

    SCOPE_FOR_TOOL = {
      "get_kit_summary" => "read:kit",
      "search_past_bids" => "read:bids",
      "get_bid_structure" => "read:bids",
      "run_calc_preview" => "read:bids",
      "propose_kit_diff" => "propose:kit",
      "create_estimate_assist_suggestions" => "propose:assist",
      "propose_workspace_patch" => "propose:workspace"
    }.freeze

    def initialize(token:)
      @token = token
      @tenant = token.tenant
    end

    def handle(body)
      request = body.is_a?(Hash) ? body : JSON.parse(body)
      raise AgentConnector::Error, "JSON-RPC 2.0 required" unless request["jsonrpc"] == "2.0"

      id = request["id"]
      result = ApplicationRecord.transaction(requires_new: true) do
        dispatch(request["method"], request["params"] || {})
      end
      { "jsonrpc" => "2.0", "id" => id, "result" => result }
    rescue AgentConnector::Error => e
      { "jsonrpc" => "2.0", "id" => request.is_a?(Hash) ? request["id"] : nil, "error" => { "code" => e.code, "message" => e.message } }
    rescue JSON::ParserError => e
      { "jsonrpc" => "2.0", "id" => nil, "error" => { "code" => -32700, "message" => "Parse error: #{e.message}" } }
    rescue StandardError => e
      { "jsonrpc" => "2.0", "id" => request.is_a?(Hash) ? request["id"] : nil, "error" => { "code" => -32603, "message" => e.message } }
    end

    private

    def dispatch(method, params)
      case method
      when "initialize"
        {
          "protocolVersion" => PROTOCOL_VERSION,
          "serverInfo" => { "name" => "living-estimate-agent-connector", "version" => "1.0.0" },
          "capabilities" => { "tools" => {} }
        }
      when "tools/list"
        { "tools" => TOOLS }
      when "tools/call"
        call_tool(params["name"], params["arguments"] || {})
      else
        raise AgentConnector::Error.new("Method not found: #{method}", code: -32601)
      end
    end

    def call_tool(name, arguments)
      scope = SCOPE_FOR_TOOL[name]
      raise AgentConnector::Error.new("Unknown tool: #{name}", code: -32601) unless scope
      raise AgentConnector::Error.new("Token missing scope #{scope}", code: -32001) unless @token.allows?(scope)

      result = Tools.public_send(name, token: @token, tenant: @tenant, arguments: arguments.with_indifferent_access)
      AuditEvent.record!(
        action: "agent_connector.tool_call",
        auditable: result[:auditable],
        agent_token: @token,
        user: @token.created_by_user,
        payload: {
          tool_name: name,
          payload_summary: arguments.keys,
          resulting_proposal_id: result[:resulting_proposal_id]
        }.compact
      )
      @token.touch_last_used!
      { "content" => [ { "type" => "text", "text" => JSON.pretty_generate(result[:data]) } ], "isError" => false }
    end
  end
end
