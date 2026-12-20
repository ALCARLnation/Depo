# frozen_string_literal: true

class EstimateAssistRunJob < ApplicationJob
  queue_as :default

  def perform(estimate_assist_run_id, tenant_id:)
    failure = nil
    Tenancy::Rls.with_tenant(tenant_id) do |tenant|
      run = EstimateAssistRun.lock.find_by!(tenant_id: tenant.id, id: EstimateInput.id(estimate_assist_run_id))
      raise ActiveRecord::RecordNotFound unless run.requested_by.estimate_writer?
      next unless run.pending? || run.failed?

      begin
        run.transaction(requires_new: true) { run.perform! }
      rescue StandardError => e
        # Discard partial proposals but retain a failed run for review.
        run.reload.record_failure!(e)
        failure = e
      end
    end
    raise failure if failure
  end
end
