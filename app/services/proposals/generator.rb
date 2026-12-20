# frozen_string_literal: true

require "liquid"

module Proposals
  # Renders a versioned ProposalTemplate against a frozen BidRevision and stores HTML + PDF.
  class Generator
    def self.call!(bid_revision:, proposal_template: nil, inclusions: "", exclusions: "")
      new(bid_revision, proposal_template, inclusions, exclusions).call!
    end

    def initialize(bid_revision, proposal_template, inclusions, exclusions)
      @revision = bid_revision
      @template = proposal_template || default_template
      @inclusions = inclusions.to_s
      @exclusions = exclusions.to_s
    end

    def call!
      raise ArgumentError, "bid revision must be frozen" unless @revision.frozen?
      raise ArgumentError, "proposal template required" if @template.blank?

      html = render_html
      snapshot = data_snapshot
      artifact = nil

      BidRevision.transaction do
        artifact = ProposalArtifact.create!(
          tenant: @revision.tenant,
          bid_revision: @revision,
          proposal_template: @template,
          template_version: @template.template_version,
          rendered_html: html,
          data_snapshot: snapshot,
          generated_at: Time.current
        )
        pdf_bytes = PdfRenderer.call(html)
        artifact.pdf.attach(
          io: StringIO.new(pdf_bytes),
          filename: "proposal-bid-#{@revision.bid_id}-rev-#{@revision.revision_number}.pdf",
          content_type: "application/pdf"
        )
        AuditEvent.record!(
          action: "proposal_artifact.generated",
          auditable: artifact,
          payload: { template_code: @template.code, template_version: @template.template_version }
        )
      end

      artifact
    end

    private

    def default_template
      kit = @revision.kit_revision
      return nil unless kit

      kit.proposal_templates.order(:id).first
    end

    def render_html
      liquid = Liquid::Template.parse(@template.body_html)
      liquid.render(stringify_keys(assigns), strict_variables: false)
    end

    def assigns
      summary = @revision.bid_summary
      {
        "company_name" => @revision.tenant.name,
        "project_name" => @revision.bid.name,
        "project_code" => @revision.bid.project_code.to_s,
        "revision_number" => @revision.revision_number.to_s,
        "total_bid_price" => decimal(summary&.total_bid_price),
        "direct_cost" => decimal(summary&.direct_cost),
        "indirect_cost" => decimal(summary&.indirect_cost),
        "markup_total" => decimal(summary&.markup_total),
        "bond_cost" => decimal(summary&.bond_cost),
        "profit_total" => decimal(summary&.profit_total),
        "tax_cost" => decimal(summary&.tax_cost),
        "inclusions" => @inclusions,
        "exclusions" => @exclusions,
        "bid_items" => @revision.bid_items.order(:position, :id).map { |item|
          {
            "owner_item_no" => item.owner_item_no,
            "description" => item.description,
            "qty" => decimal(item.qty),
            "unit" => item.unit,
            "direct_cost" => decimal(item.direct_cost, 2)
          }
        }
      }
    end

    def data_snapshot
      {
        "bid_id" => @revision.bid_id,
        "bid_revision_id" => @revision.id,
        "frozen_at" => @revision.frozen_at&.iso8601,
        "kit_revision_id" => @revision.kit_revision_id,
        "template_code" => @template.code,
        "template_version" => @template.template_version,
        "assigns" => assigns.except("bid_items").merge("bid_item_count" => @revision.bid_items.count)
      }
    end

    def decimal(value, scale = 2)
      return "" if value.nil?

      Bids::DecimalFormat.call(value, scale)
    end

    def stringify_keys(hash)
      hash.transform_keys(&:to_s).transform_values do |v|
        case v
        when Hash then stringify_keys(v)
        when Array then v.map { |i| i.is_a?(Hash) ? stringify_keys(i) : i }
        else v
        end
      end
    end
  end
end
