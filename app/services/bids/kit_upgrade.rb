# frozen_string_literal: true

require "bigdecimal"
require "bigdecimal/util"

module Bids
  # Offer / preview / accept / decline upgrading a draft bid's pinned KitRevision to published HEAD.
  # Rematerializes rates only for ActivityResources with lineage `pinned_kit` (overrides stay put).
  class KitUpgrade
    PINNED_LINEAGE = "pinned_kit"

    def self.offer!(bid_revision:, by:, to_kit: nil)
      new(bid_revision).offer!(by: by, to_kit: to_kit)
    end

    def self.accept!(offer:, by:)
      new(offer.bid_revision).accept!(offer: offer, by: by)
    end

    def self.decline!(offer:, by:)
      new(offer.bid_revision).decline!(offer: offer, by: by)
    end

    def initialize(bid_revision)
      @revision = bid_revision
    end

    def offer!(by:, to_kit: nil)
      raise Bids::FrozenError, "cannot offer upgrade on frozen revision" if @revision.frozen?
      raise ArgumentError, "revision has no pinned kit" if @revision.kit_revision_id.blank?

      from_kit = @revision.kit_revision
      head = to_kit || KitRevision.unscoped_for_tenant(@revision.tenant).published.order(version: :desc).first
      raise ArgumentError, "no published kit HEAD" unless head
      raise ArgumentError, "already on kit HEAD v#{head.version}" if head.id == from_kit.id

      existing = KitUpgradeOffer.unscoped_for_tenant(@revision.tenant)
        .pending.find_by(bid_revision_id: @revision.id)
      return existing if existing&.to_kit_revision_id == head.id

      existing&.update!(status: "declined", resolved_by: by, resolved_at: Time.current)

      preview = build_impact_preview(from_kit: from_kit, to_kit: head)
      offer = KitUpgradeOffer.create!(
        tenant: @revision.tenant,
        bid_revision: @revision,
        from_kit_revision: from_kit,
        to_kit_revision: head,
        offered_by: by,
        status: "pending",
        impact_preview: preview
      )
      AuditEvent.record!(
        action: "kit_upgrade_offer.created",
        auditable: offer,
        user: by,
        payload: {
          from_version: from_kit.version,
          to_version: head.version,
          total_bid_delta: preview["total_bid_delta"]
        }
      )
      offer
    end

    def accept!(offer:, by:)
      raise ArgumentError, "offer not pending" unless offer.pending?
      raise Bids::FrozenError, "revision is frozen" if @revision.frozen?
      raise ArgumentError, "offer/revision mismatch" unless offer.bid_revision_id == @revision.id

      raise ArgumentError, "offer is stale" unless @revision.kit_revision_id == offer.from_kit_revision_id

      BidRevision.transaction do
        apply_kit!(offer.to_kit_revision)
        @revision.recalculate!
        offer.update!(status: "accepted", resolved_by: by, resolved_at: Time.current)
      end

      AuditEvent.record!(
        action: "kit_upgrade_offer.accepted",
        auditable: offer,
        user: by,
        payload: { to_version: offer.to_kit_revision.version }
      )
      offer
    end

    def decline!(offer:, by:)
      raise ArgumentError, "offer not pending" unless offer.pending?

      offer.update!(status: "declined", resolved_by: by, resolved_at: Time.current)
      AuditEvent.record!(
        action: "kit_upgrade_offer.declined",
        auditable: offer,
        user: by,
        payload: { to_version: offer.to_kit_revision.version }
      )
      offer
    end

    private

    def build_impact_preview(from_kit:, to_kit:)
      before_items = item_cost_map
      before_summary = summary_totals

      after_items = nil
      after_summary = nil
      BidRevision.transaction(requires_new: true) do
        apply_kit!(to_kit)
        @revision.recalculate!
        after_items = item_cost_map
        after_summary = summary_totals
        raise ActiveRecord::Rollback
      end
      @revision.reload

      items = @revision.bid_items.order(:position, :id).map do |item|
        before = before_items[item.id] || zero
        after = after_items[item.id] || zero
        {
          "bid_item_id" => item.id,
          "owner_item_no" => item.owner_item_no,
          "description" => item.description,
          "before_direct_cost" => money(before),
          "after_direct_cost" => money(after),
          "delta" => money(after - before)
        }
      end

      {
        "from_version" => from_kit.version,
        "to_version" => to_kit.version,
        "items" => items,
        "before_direct_cost" => money(before_summary[:direct]),
        "after_direct_cost" => money(after_summary[:direct]),
        "before_total_bid" => money(before_summary[:total]),
        "after_total_bid" => money(after_summary[:total]),
        "total_direct_delta" => money(after_summary[:direct] - before_summary[:direct]),
        "total_bid_delta" => money(after_summary[:total] - before_summary[:total])
      }
    end

    def apply_kit!(kit)
      rematerialize_pinned_rates!(kit)
      @revision.update!(
        kit_revision: kit,
        burden_snapshot: snapshot_burden(kit),
        shift_calendars: snapshot_shifts(kit)
      )
    end

    def rematerialize_pinned_rates!(kit)
      resources_by_code = kit.resources.index_by(&:code)
      ActivityResource.unscoped_for_tenant(@revision.tenant)
        .joins(activity: :bid_item)
        .where(bid_items: { bid_revision_id: @revision.id })
        .where(rate_source_lineage: PINNED_LINEAGE)
        .find_each do |ar|
          res = resources_by_code[ar.resource_code]
          next unless res

          ar.update!(
            resource_id: res.id,
            resource_class: res.resource_class,
            base_rate: res.base_rate,
            ownership_rate: res.ownership_rate,
            operating_rate: res.operating_rate,
            standby_rate: res.standby_rate
          )
        end
    end

    def snapshot_burden(kit)
      table = kit.burden_tables.order(:id).first
      return @revision.burden_snapshot if table.nil?

      {
        "payroll_tax_pct" => table.payroll_tax_pct.to_s,
        "workers_comp_pct" => table.workers_comp_pct.to_s,
        "union_fringe_per_hr" => table.union_fringe_per_hr.to_s,
        "ot_multiplier" => table.ot_multiplier.to_s,
        "dt_multiplier" => table.dt_multiplier.to_s
      }
    end

    def snapshot_shifts(kit)
      kit.shift_calendars.each_with_object({}) do |cal, hash|
        hash[cal.code] = {
          "default_shift_hrs" => cal.default_shift_hrs.to_s,
          "st_hrs_per_shift" => cal.st_hrs_per_shift.to_s,
          "ot_hrs_per_shift" => cal.ot_hrs_per_shift.to_s,
          "days_per_week" => cal.days_per_week
        }
      end.presence || @revision.shift_calendars
    end

    def item_cost_map
      @revision.bid_items.pluck(:id, :direct_cost).to_h.transform_values { |v| BigDecimal(v.to_s) }
    end

    def summary_totals
      summary = @revision.bid_summary
      {
        direct: BigDecimal((summary&.direct_cost || 0).to_s),
        total: BigDecimal((summary&.total_bid_price || 0).to_s)
      }
    end

    def money(value)
      Bids::DecimalFormat.call(value, 2)
    end

    def zero
      BigDecimal("0")
    end
  end
end
