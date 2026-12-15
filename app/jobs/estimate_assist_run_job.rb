# frozen_string_literal: true

class EstimateAssistRunJob < ApplicationJob
  queue_as :default

  def perform(estimate_assist_run_id)
    run = EstimateAssistRun.unscoped.find(estimate_assist_run_id)
    previous_tenant = Current.tenant
    Current.tenant = run.tenant
    Tenancy::Rls.set_tenant!(run.tenant_id)
    run.perform!
  ensure
    Tenancy::Rls.clear!
    Current.tenant = previous_tenant
  end
end
