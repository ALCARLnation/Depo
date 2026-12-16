# frozen_string_literal: true

class DashboardController < ApplicationController
  def show
    @tenant = Current.tenant
    @published_kit = KitRevision.published.order(version: :desc).first
    @open_proposals = KitChangeProposal.open_proposals.order(created_at: :desc).limit(10)
    @walkthrough_steps = Demo::WalkthroughHub.steps_for(tenant: @tenant, user: Current.user)
  end
end
