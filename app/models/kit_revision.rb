# frozen_string_literal: true

class KitRevision < ApplicationRecord
  include TenantScoped

  STATUSES = %w[draft published].freeze

  belongs_to :published_by, class_name: "User", optional: true
  has_many :cost_codes, dependent: :destroy
  has_many :resources, dependent: :destroy
  has_many :burden_tables, dependent: :destroy
  has_many :shift_calendars, dependent: :destroy
  has_many :crews, dependent: :destroy
  has_many :assemblies, dependent: :destroy
  has_many :formula_rules, dependent: :destroy
  has_many :proposal_templates, dependent: :destroy
  has_many :kit_change_proposals, foreign_key: :base_kit_revision_id, inverse_of: :base_kit_revision, dependent: :restrict_with_exception

  validates :version, presence: true, uniqueness: { scope: :tenant_id }
  validates :status, inclusion: { in: STATUSES }

  scope :published, -> { where(status: "published") }
  scope :drafts, -> { where(status: "draft") }

  def published?
    status == "published"
  end

  def draft?
    status == "draft"
  end

  def publish!(by:)
    raise "already published" if published?

    update!(
      status: "published",
      published_at: Time.current,
      published_by: by,
      snapshot: build_snapshot
    )
    AuditEvent.record!(action: "kit_revision.published", auditable: self, payload: { version: version })
    self
  end

  def build_snapshot
    {
      version: version,
      cost_codes: cost_codes.map { |c| c.attributes.slice("code", "description", "cost_class") },
      resources: resources.map { |r|
        r.attributes.slice(
          "code", "description", "resource_class", "unit",
          "base_rate", "operating_rate", "ownership_rate", "standby_rate"
        ).merge("burden_table_code" => r.burden_table&.code)
      },
      burden_tables: burden_tables.map { |b|
        b.attributes.slice(
          "code", "description", "payroll_tax_pct", "workers_comp_pct",
          "union_fringe_per_hr", "ot_multiplier", "dt_multiplier"
        )
      },
      shift_calendars: shift_calendars.map { |s|
        s.attributes.slice(
          "code", "description", "default_shift_hrs", "st_hrs_per_shift",
          "ot_hrs_per_shift", "days_per_week"
        )
      },
      crews: crews.map { |crew|
        {
          "code" => crew.code,
          "description" => crew.description,
          "default_shift_calendar_code" => crew.default_shift_calendar&.code,
          "members" => crew.crew_members.map { |m|
            {
              "resource_code" => m.resource.code,
              "qty" => m.qty.to_s("F"),
              "utilization_factor" => m.utilization_factor.to_s("F")
            }
          }
        }
      },
      assemblies: assemblies.map { |a| a.attributes.slice("code", "description", "structure") },
      formula_rules: formula_rules.map { |f| f.attributes.slice("code", "rule_type", "description", "expression") },
      proposal_templates: proposal_templates.map { |p|
        p.attributes.slice("code", "name", "template_version", "body_html")
      }
    }
  end

  def self.next_version_for(tenant)
    unscoped_for_tenant(tenant).maximum(:version).to_i + 1
  end
end
