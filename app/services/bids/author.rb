# frozen_string_literal: true

module Bids
  # Structural edits resolve every identifier through the selected revision.
  # The grid controller holds its version lock through serialization.
  class Author
    def initialize(revision, input)
      @revision = revision
      @input = input
    end

    def call!
      raise ArgumentError, "Estimator access required" unless Current.user&.estimate_writer?
      raise ActiveRecord::RecordNotFound unless Current.tenant == @revision.tenant

      @revision.with_lock(requires_new: true) do
        raise FrozenError, "Revision is frozen" unless @revision.draft? && !@revision.frozen?

        record = perform!
        @revision.recalculate!
        AuditEvent.record!(action: "bid_revision.authored", auditable: @revision, user: Current.user,
          payload: { operation: @input[:operation], record_type: record.class.name, record_id: record.id })
        GridSerializer.call(@revision.reload).merge(focus_id: focus_id(record))
      end
    end

    private

    def perform!
      case @input[:operation]
      when "item" then add_item
      when "activity" then add_activity
      when "resource" then add_resource
      when "crew" then add_crew
      when "pricing" then price
      when "copy" then copy(source)
      when "up", "down" then move(source)
      when "delete" then remove(source)
      else raise ArgumentError, "Unknown operation"
      end
    end

    def decimal(key, positive: false, scale: 4)
      raw = @input[key]
      unless raw.is_a?(String) && raw.match?(/\A\d{1,14}(?:\.\d{1,#{scale}})?\z/)
        raise ArgumentError, "#{key.to_s.humanize} requires a nonnegative decimal with up to #{scale} decimal places"
      end
      number = BigDecimal(raw)
      raise ArgumentError, "#{key.to_s.humanize} must be positive" if positive && number.zero?

      number
    end

    def activities
      Activity.joins(:bid_item).where(bid_items: { bid_revision_id: @revision.id })
    end

    def source
      case @input[:kind]
      when "bid_item" then @revision.bid_items.find(@input[:id])
      when "activity" then activities.find(@input[:id])
      when "activity_resource" then ActivityResource.where(activity_id: activities.select(:id)).find(@input[:id])
      else raise ArgumentError, "Select an estimate row"
      end
    end

    def focus_id(record)
      return if record.destroyed? || record == @revision

      "#{record.class.name.underscore}:#{record.id}"
    end

    def next_position(records)
      records.maximum(:position).to_i + 1
    end

    def add_item
      items = @revision.bid_items
      number = @input[:owner_item_no].to_s.strip
      raise ArgumentError, "Item number already exists" if items.exists?(owner_item_no: number)

      items.create!(owner_item_no: number, description: @input[:description], unit: @input[:unit],
        qty: decimal(:qty, positive: true), item_type: @input[:item_type], position: next_position(items),
        lump_amount: (@input[:item_type] == "indirect" && @input[:lump_amount].present? ? decimal(:lump_amount, scale: 2) : nil))
    end

    def target_item
      item = @revision.bid_items.find(@input[:parent_id])
      raise ArgumentError, "Lump sum items cannot contain activities" if item.lump_amount.present?

      item
    end

    def add_activity
      item = target_item
      mode = @input[:calc_mode]
      item.activities.create!(description: @input[:description], qty: decimal(:qty, positive: true),
        unit: @input[:unit], calc_mode: mode, production_unit: "units_per_hr",
        production_rate: mode == "production" ? decimal(:production_rate, positive: true) : nil,
        duration_hours: mode == "fixed_hours" ? decimal(:duration_hours, positive: true) : "0",
        position: next_position(item.activities))
    end

    def add_resource
      resources = activities.find(@input[:parent_id]).activity_resources
      kind = @input[:resource_class]
      if @input[:quote_id].present?
        quote = @revision.quotes.awarded.find(@input[:quote_id])
        return resources.create!(resource_code: quote.vendor_name, resource_class: "subcontract",
          qty: "1", base_rate: quote.amount, rate_source_lineage: "bid_override", position: next_position(resources),
          rationale_note: "Awarded quote ##{quote.id} · #{quote.vendor_name}")
      end
      rate = decimal(:rate)
      resources.create!(resource_code: @input[:resource_code], resource_class: kind,
        qty: decimal(:qty, positive: true), position: next_position(resources),
        base_rate: kind == "equipment" ? "0" : rate, operating_rate: kind == "equipment" ? rate : "0",
        rate_source_lineage: "activity_override")
    end

    def add_crew
      activity = activities.find(@input[:parent_id])
      crew = @revision.kit_revision.crews.find(@input[:crew_id])
      members = crew.crew_members.includes(:resource).order(:id)
      raise ArgumentError, "Crew has no members" if members.empty?

      offset = next_position(activity.activity_resources)
      members.each_with_index do |member, index|
        resource = member.resource
        raise ArgumentError, "Crew resource outside pinned kit" unless resource.kit_revision_id == @revision.kit_revision_id

        activity.activity_resources.create!(resource: resource, resource_code: resource.code,
          resource_class: resource.resource_class, qty: member.qty, utilization_factor: member.utilization_factor,
          base_rate: resource.base_rate, ownership_rate: resource.ownership_rate, operating_rate: resource.operating_rate,
          standby_rate: resource.standby_rate, rate_source_lineage: "pinned_kit", position: offset + index)
      end
      activity
    end

    def price
      method = @input[:spread_method]
      raise ArgumentError, "Unsupported allocation" unless %w[pro_rata_cost pro_rata_labor].include?(method)

      tiers = case @input[:bond_mode]
      when "keep" then @revision.bond_tiers
      when "default" then Creator::DEFAULT_BOND_TIERS
      when "flat"
        rate = decimal(:bond_rate)
        raise ArgumentError, "Bond rate must be below 1" if rate >= 1

        [ { "rate" => rate.to_s("F") } ]
      else raise ArgumentError, "Unsupported bond schedule"
      end
      @revision.update!(markup_pct: decimal(:markup_pct), profit_pct: decimal(:profit_pct),
        tax_pct: decimal(:tax_pct), spread_method: method, bond_tiers: tiers)
      @revision
    end

    def siblings(record)
      case record
      when BidItem then @revision.bid_items
      when Activity then record.bid_item.activities
      when ActivityResource then record.activity.activity_resources
      end
    end

    def move(record)
      rows = siblings(record).reorder(:position, :id).to_a
      from = rows.index(record)
      to = from + (@input[:operation] == "up" ? -1 : 1)
      raise ArgumentError, "Already at the edge" unless to.between?(0, rows.size - 1)

      rows.insert(to, rows.delete_at(from))
      rows.each_with_index { |row, index| row.update!(position: index) if row.position != index }
      record
    end

    def copy(record)
      parent = case record
      when BidItem then @revision.bid_items
      when Activity then target_item.activities
      when ActivityResource then activities.find(@input[:parent_id]).activity_resources
      end
      clone_tree(record, parent, next_position(parent))
    end

    def clone_tree(record, association, position)
      copy = record.dup
      copy.position = position
      if record.is_a?(BidItem)
        number = @input[:owner_item_no].to_s.strip
        raise ArgumentError, "Item number already exists" if association.exists?(owner_item_no: number)

        copy.owner_item_no = number
      end
      association << copy
      raise ActiveRecord::RecordInvalid.new(copy) unless copy.persisted?
      children = case record
      when BidItem then :activities
      when Activity then :activity_resources
      end
      if children
        record.public_send(children).each_with_index do |child, index|
          clone_tree(child, copy.public_send(children), index)
        end
      end
      copy
    end

    def remove(record)
      raise ArgumentError, "Confirm deletion" unless @input[:confirm] == record.id.to_s

      @revision.spread_allocations.where(source_bid_item: record).delete_all if record.is_a?(BidItem)
      record.destroy!
    end
  end
end
