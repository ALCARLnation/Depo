# frozen_string_literal: true

module EstimateAssist
  # Tenant-scoped retrieval of past bid structures to suggest activity/crew templates.
  class DraftFromSimilar
    def self.call(bid_revision, input: {})
      new(bid_revision, input).call
    end

    def initialize(bid_revision, input)
      @revision = bid_revision
      @input = (input || {}).with_indifferent_access
      @query = @input[:query].presence || @revision.bid.name
    end

    def call
      similar_items = search_similar_items
      return [ empty_suggestion ] if similar_items.empty?

      similar_items.first(5).map do |item|
        {
          "source" => "draft_from_similar",
          "severity" => "info",
          "code" => "suggested_structure",
          "from_bid_item_id" => item.id,
          "from_bid_id" => item.bid_revision.bid_id,
          "owner_item_no" => item.owner_item_no,
          "description" => item.description,
          "message" => "Reuse structure from #{item.bid_revision.bid.name} item #{item.owner_item_no}: #{item.description}",
          "suggested_activities" => item.activities.order(:position, :id).map { |a|
            {
              "key" => a.key,
              "description" => a.description,
              "calc_mode" => a.calc_mode,
              "unit" => a.unit,
              "production_rate" => a.production_rate && Bids::DecimalFormat.call(a.production_rate),
              "production_unit" => a.production_unit,
              "shift_calendar_key" => a.shift_calendar_key,
              "resources" => a.activity_resources.map { |ar|
                {
                  "resource_code" => ar.resource_code,
                  "qty" => Bids::DecimalFormat.call(ar.qty),
                  "resource_class" => ar.resource_class
                }
              }
            }
          }
        }
      end
    end

    private

    def search_similar_items
      scope = BidItem.unscoped_for_tenant(@revision.tenant)
        .joins(bid_revision: :bid)
        .where.not(bid_revision_id: @revision.id)
        .includes(activities: :activity_resources, bid_revision: :bid)

      q = "%#{ActiveRecord::Base.sanitize_sql_like(@query.to_s.downcase)}%"
      scope.where("LOWER(bid_items.description) LIKE ? OR LOWER(bids.name) LIKE ?", q, q)
        .order("bid_revisions.updated_at DESC")
        .limit(10)
        .to_a
    end

    def empty_suggestion
      {
        "source" => "draft_from_similar",
        "severity" => "low",
        "code" => "no_similar",
        "message" => "No similar past bid items found for query '#{@query}' within this tenant."
      }
    end
  end
end
