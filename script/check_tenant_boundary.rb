# frozen_string_literal: true

# Run only in a disposable integration database. Fixture setup uses the test
# administrator. All assertions use a new physical login against the same DB.
config = ActiveRecord::Base.connection_db_config.configuration_hash
abort "Disposable test database required" unless Rails.env.test? && config.fetch(:database).end_with?("_test")
runtime = ENV.fetch("RUNTIME_ROLE")
password = SecureRandom.hex(16)
tag = SecureRandom.hex(6)
fixtures = %w[alpha beta].map do |label|
  tenant = Tenant.create!(slug: "#{label}-#{tag}", name: label, agent_connector_enabled: true)
  Current.set(tenant: tenant) do
    user = tenant.users.create!(name: label, email_address: "#{tag}@example.test", password: password, role: "admin")
    _token, raw = AgentToken.mint!(name: label, scopes: [ "read:bids" ], created_by_user: user)
    bid = Bid.create!(name: tenant.slug, status: "open")
    revision = bid.bid_revisions.create!(revision_number: 1, status: "draft", spread_method: "pro_rata_cost")
    run = EstimateAssistRun.create!(bid_revision: revision, requested_by: user, run_type: "outlier_scan")
    { id: tenant.id, slug: tenant.slug, user: user.id, email: user.email_address, token: raw, bid: bid.id, run: run.id, revision: revision.id }
  end
end
Current.reset
ActiveRecord::Base.establish_connection(config.merge(username: runtime, password: ENV["RUNTIME_PASSWORD"]))
ENV["VERIFY_RUNTIME_ROLE"] = "1"
db = ApplicationRecord.connection
raise "Wrong login" unless db.select_value("SELECT session_user") == runtime
Tenancy::Rls.verify_runtime!(db)
raise "Excess privileges" if db.select_value(<<~SQL)
  SELECT has_column_privilege('users', 'role', 'UPDATE')
    OR has_table_privilege('audit_events', 'UPDATE, DELETE')
    OR NOT has_column_privilege('proposal_artifacts', 'updated_at', 'UPDATE')
    OR has_column_privilege('proposal_artifacts', 'rendered_html', 'UPDATE')
    OR has_table_privilege('schema_migrations', 'INSERT')
    OR has_table_privilege('tenants', 'INSERT, DELETE')
SQL

def denied(error)
  yield
  raise "Forbidden operation succeeded"
rescue error => e
  e
end

def closed!
  db = ApplicationRecord.connection
  raise "Leaked scope" if Current.tenant || db.select_value("SELECT public.le_current_tenant()")
  %w[tenants users sessions bids agent_tokens active_storage_blobs].each do |table|
    raise "Unbound read on #{table}" unless db.select_value("SELECT count(*) FROM #{table}").zero?
  end
end

a, b = fixtures
closed!
db.execute("SELECT set_config('app.current_tenant_id', '#{a[:id]}', true)")
closed!
db.transaction do
  db.execute("SELECT set_config('app.current_tenant_id', '#{a[:id]}', false), set_config('app.tenant_xid', pg_current_xact_id()::text, false)")
end
closed!
db.execute("RESET app.current_tenant_id; RESET app.tenant_xid")
failure = denied(ActiveRecord::StatementInvalid) do
  Tenancy::Rls.with_tenant(a[:id]) do
    db.execute("UPDATE bids SET tenant_id = #{b[:id]} WHERE id = #{a[:bid]}")
  end
end
raise "Missing RLS write check" unless failure.cause.is_a?(PG::InsufficientPrivilege)
denied(ActiveRecord::InvalidForeignKey) do
  Tenancy::Rls.with_tenant(a[:id]) do
    db.execute("UPDATE bid_revisions SET revision_number = 42, bid_id = #{b[:bid]} WHERE id = #{a[:revision]}")
  end
end
closed!

fixtures.each do |own|
  other = (fixtures - [ own ]).first
  Tenancy::Rls.with_tenant(own[:id]) do
    raise "Unscoped read" unless Bid.unscoped.pluck(:id) == [ own[:bid] ]
    quote = Quote.create!(bid_revision_id: own[:revision], vendor_name: "Synthetic", amount: "100.00", status: "received")
    quote.pdf_attachment.attach(io: StringIO.new("%PDF-test"), filename: "test.pdf", content_type: "application/pdf")
  end
  closed!
  Tenancy::Rls.with_tenant(own[:id]) do
    raise "Wrong attachment" unless ActiveStorage::Blob.pluck(:tenant_id) == [ own[:id] ]
    raise "Wrong file" unless Quote.first.pdf_attachment.download == "%PDF-test"
  end

  denied(ActiveRecord::RecordNotFound) { PasswordResetJob.perform_now(own[:id], other[:user]) }
  PasswordResetJob.perform_now(own[:id], own[:user])
  message = ActionMailer::Base.deliveries.last
  raise "Incorrect reset routing" unless message.to == [ own[:email] ] && message.text_part.decoded.include?(own[:slug])
  closed!

  web = ActionDispatch::Integration::Session.new(Rails.application)
  web.post "/session", params: { tenant_slug: own[:slug], email_address: own[:email], password: password }
  raise "Login failed" unless web.response.redirect?
  web.get "/bids"
  raise "Web isolation failed" unless web.response.ok? && web.response.body.include?(own[:slug]) && !web.response.body.include?(other[:slug])
  web.get "/bids/#{other[:bid]}"
  raise "Cross-tenant request" unless web.response.not_found?
  web.get "/bids/#{own[:bid]}suffix"
  raise "Partial record identifier" unless web.response.not_found?
  web.delete "/session"
  web.get "/bids"
  raise "Logout failed" unless web.response.redirect?
  closed!

  denied(ActiveRecord::RecordNotFound) { EstimateAssistRunJob.perform_now(other[:run], tenant_id: own[:id]) }
  job = EstimateAssistRunJob.new(own[:run], tenant_id: own[:id])
  ActiveJob::Base.execute(job.serialize)
  Tenancy::Rls.with_tenant(own[:id]) do
    raise "Wrong job" unless EstimateAssistRun.find(own[:run]).completed?
  end
  closed!

  rpc = { jsonrpc: "2.0", id: 1, method: "tools/call", params: { name: "search_past_bids", arguments: { query: tag } } }
  web.post "/api/v1/mcp", params: rpc, as: :json, headers: { "Authorization" => "Bearer #{own[:token]}" }
  body = web.response.body
  raise "MCP isolation failed" unless web.response.ok? && body.include?(own[:slug]) && !body.include?(other[:slug])
  Tenancy::Rls.with_tenant(own[:id]) { AgentToken.first.revoke! }
  web.post "/api/v1/mcp", params: rpc, as: :json, headers: { "Authorization" => "Bearer #{own[:token]}" }
  raise "Revoked token accepted" unless web.response.unauthorized?
  closed!
end
puts "Restricted login passed SQL, attachment, request, job and MCP isolation checks"
