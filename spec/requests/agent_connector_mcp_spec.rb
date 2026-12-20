# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Agent Connector MCP", type: :request do
  def mcp_post(raw_token, body)
    post "/api/v1/mcp",
         params: body,
         as: :json,
         headers: { "Authorization" => "Bearer #{raw_token}" }
  end

  def rpc(method, params = {}, id: 1)
    { "jsonrpc" => "2.0", "id" => id, "method" => method, "params" => params }
  end

  it "rejects previously issued tokens after an administrator becomes a viewer" do
    tenant = create_tenant!
    admin = create_user!(tenant: tenant, role: "admin")
    tenant.enable_agent_connector!
    _token, raw = as_tenant(tenant) do
      AgentToken.mint!(name: "bot", scopes: AgentToken::ALLOWED_SCOPES, created_by_user: admin)
    end
    admin.update!(role: "viewer")
    mcp_post(raw, rpc("tools/list"))
    expect(response).to have_http_status(:unauthorized)
  end

  it "rejects when connector disabled" do
    tenant = create_tenant!
    admin = create_user!(tenant: tenant, role: "admin")
    raw = nil
    as_tenant(tenant) do
      _token, raw = AgentToken.mint!(name: "bot", scopes: AgentToken::ALLOWED_SCOPES, created_by_user: admin)
    end

    mcp_post(raw, rpc("tools/list"))
    expect(response).to have_http_status(:forbidden)
    expect(response.parsed_body.dig("error", "message")).to match(/disabled/i)
  end

  it "lists tools, blocks cross-tenant reads, and opens propose-only kit diffs" do
    tenant_a = create_tenant!(slug: "tenant-a-#{SecureRandom.hex(2)}")
    tenant_b = create_tenant!(slug: "tenant-b-#{SecureRandom.hex(2)}")
    admin_a = create_user!(tenant: tenant_a, role: "admin")

    kit_a = nil
    revision_b = nil
    raw_a = nil

    as_tenant(tenant_a) do
      kit_a = Seeds::DefaultCivilKit.seed!(tenant: tenant_a, published_by: admin_a)
      tenant_a.enable_agent_connector!
      _t, raw_a = AgentToken.mint!(name: "a", scopes: AgentToken::ALLOWED_SCOPES, created_by_user: admin_a)
    end

    as_tenant(tenant_b) do
      bid = Bid.create!(tenant: tenant_b, name: "Secret Bid", project_code: "SECRET", status: "open")
      revision_b = bid.bid_revisions.create!(
        tenant: tenant_b,
        revision_number: 1,
        status: "draft",
        markup_pct: "0.10",
        spread_method: "pro_rata_cost",
        burden_snapshot: {},
        bond_tiers: [],
        shift_calendars: {}
      )
    end

    mcp_post(raw_a, rpc("tools/list"))
    expect(response).to have_http_status(:ok)
    names = response.parsed_body.dig("result", "tools").map { |t| t["name"] }
    expect(names).to include("propose_kit_diff", "get_kit_summary", "create_estimate_assist_suggestions")

    mcp_post(raw_a, rpc("tools/call", {
      "name" => "get_bid_structure",
      "arguments" => { "bid_revision_id" => revision_b.id }
    }))
    expect(response.parsed_body.dig("error", "message")).to match(/not found/i)

    resource = as_tenant(tenant_a) { kit_a.resources.find_by!(code: "EX-336") }
    before = resource.operating_rate
    mcp_post(raw_a, rpc("tools/call", {
      "name" => "propose_kit_diff",
      "arguments" => {
        "title" => "MCP rate bump",
        "rationale" => "from agent",
        "diff_set" => [ {
          "op" => "update_resource_rate",
          "code" => "EX-336",
          "operating_rate" => "200.0000",
          "before_operating_rate" => Bids::DecimalFormat.call(before)
        } ]
      }
    }))
    expect(response).to have_http_status(:ok)
    payload = JSON.parse(response.parsed_body.dig("result", "content", 0, "text"))
    proposal_id = payload.fetch("kit_change_proposal_id")

    as_tenant(tenant_a) do
      proposal = KitChangeProposal.find(proposal_id)
      expect(proposal).to be_open
      expect(proposal.author_type).to eq("ai_agent")
      expect(kit_a.reload.resources.find_by!(code: "EX-336").operating_rate).to eq(before)
      expect(AuditEvent.where(action: "agent_connector.tool_call").count).to be >= 1
    end
  end

  it "blocks tools when token lacks scope" do
    tenant = create_tenant!
    admin = create_user!(tenant: tenant, role: "admin")
    raw = nil
    as_tenant(tenant) do
      tenant.enable_agent_connector!
      _t, raw = AgentToken.mint!(name: "read-only", scopes: [ "read:bids" ], created_by_user: admin)
    end

    mcp_post(raw, rpc("tools/call", {
      "name" => "propose_kit_diff",
      "arguments" => { "title" => "x", "rationale" => "y", "diff_set" => [] }
    }))
    expect(response.parsed_body.dig("error", "message")).to match(/scope/i)
  end
end
