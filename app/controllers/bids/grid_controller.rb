# frozen_string_literal: true

module Bids
  class GridController < ApplicationController
    before_action :set_revision
    before_action :require_writer!, only: %i[ author update insert_assembly duplicate_activity ]

    around_action :check_grid_version, except: :show

    # GET — full grid JSON (rows as strings for money/qty/rates)
    def show
      render json: Bids::GridSerializer.call(@revision)
    end

    def author
      return render json: { error: "Reload this revision" }, status: :conflict if request.headers["X-Grid-Version"].blank?

      input = params.require(:edit).permit(:operation, :kind, :id, :parent_id, :confirm, :description,
        :owner_item_no, :item_type, :unit, :qty, :lump_amount, :calc_mode, :production_rate,
        :duration_hours, :resource_class, :resource_code, :rate, :crew_id, :quote_id, :spread_method,
        :markup_pct, :profit_pct, :tax_pct, :bond_mode, :bond_rate)
      render json: Bids::Author.new(@revision, input).call!
    rescue ActiveRecord::RecordNotFound
      render json: { error: "Row unavailable in this revision" }, status: :unprocessable_content
    rescue ArgumentError, ActiveRecord::RecordInvalid, ActiveRecord::RangeError => e
      render json: { error: e.message }, status: :unprocessable_content
    end

    # PATCH — batch cell patches then recalculate; returns refreshed grid JSON
    def update
      patches = Array(params.require(:patches)).map { |p| p.permit(:kind, :id, :field, :value).to_h }
      payload = Bids::BatchPatch.call!(bid_revision: @revision, patches: patches)
      render json: payload
    rescue Bids::FrozenError => e
      render json: { error: e.message }, status: :locked
    rescue ArgumentError, ActiveRecord::RecordInvalid, ActiveRecord::RecordNotFound => e
      render json: { error: e.message }, status: :unprocessable_entity
    end

    # POST — insert kit assembly under a bid item
    def insert_assembly
      item = @revision.bid_items.find(EstimateInput.id(params.require(:bid_item_id)))
      assembly = @revision.kit_revision.assemblies.find(EstimateInput.id(params.require(:assembly_id)))
      payload = Bids::AssemblyInserter.call!(
        bid_revision: @revision,
        bid_item: item,
        assembly: assembly
      )
      AuditEvent.record!(
        action: "bid_revision.assembly_inserted",
        auditable: @revision,
        payload: { assembly_id: assembly.id, bid_item_id: item.id }
      )
      render json: payload
    rescue Bids::FrozenError => e
      render json: { error: e.message }, status: :locked
    rescue ArgumentError, ActiveRecord::RecordInvalid, ActiveRecord::RecordNotFound => e
      render json: { error: e.message }, status: :unprocessable_entity
    end

    # POST — duplicate an activity (+ resources) for workspace hotkey Ctrl+D
    def duplicate_activity
      payload = Bids::ActivityDuplicator.call!(
        bid_revision: @revision,
        activity_id: EstimateInput.id(params.require(:activity_id))
      )
      AuditEvent.record!(
        action: "bid_revision.activity_duplicated",
        auditable: @revision,
        payload: { activity_id: params[:activity_id] }
      )
      render json: payload
    rescue Bids::FrozenError => e
      render json: { error: e.message }, status: :locked
    rescue ArgumentError, ActiveRecord::RecordInvalid, ActiveRecord::RecordNotFound => e
      render json: { error: e.message }, status: :unprocessable_entity
    end

    private

    def check_grid_version
      @revision.with_lock(requires_new: true) do
        version = request.headers["X-Grid-Version"]
        if @revision.frozen? || !@revision.draft?
          render json: { error: "Revision is frozen" }, status: :locked
        elsif version && version != @revision.grid_version
          render json: { error: "Revision changed. Reload before editing." }, status: :conflict
        else
          yield
          raise ActiveRecord::Rollback if response.status >= 400
        end
      end
    end

    def set_revision
      @bid = Bid.find(params[:bid_id])
      @revision = @bid.bid_revisions.find(params[:bid_revision_id])
    end

    def require_writer!
      return if Current.user&.estimate_writer?

      render json: { error: "Estimator access required." }, status: :forbidden
    end
  end
end
