# frozen_string_literal: true

class AuditEventsController < ApplicationController
  before_action :require_admin!
  before_action :set_event, only: :show

  def index
    scope = AuditEvent.order(created_at: :desc, id: :desc)
    if params[:action_name].present?
      scope = scope.where(action: params[:action_name].to_s)
    end
    @events = scope.limit(100)
    @action_filter = params[:action_name].to_s
    @known_actions = AuditEvent.distinct.order(:action).pluck(:action)
  end

  def show
  end

  private

  def set_event
    @event = AuditEvent.find(params[:id])
  end
end
