# frozen_string_literal: true

namespace :benchmark do
  desc "Build a synthetic ~10k-activity bid and time Calc::Engine.recalculate! (dev/benchmark only)"
  task grid_10k: :environment do
    abort "Synthetic benchmark disabled in production" if Rails.env.production?
    require "benchmark"

    Tenancy::Rls.with_seed_tenant("bench-10k", "Benchmark Tenant") do |tenant|
      user = User.unscoped.find_or_create_by!(tenant_id: tenant.id, email_address: "bench@bench-10k.local") do |u|
        u.name = "Bench"
        u.role = "owner"
        u.password = "BenchPass123!"
        u.password_confirmation = "BenchPass123!"
      end

      bid = Bid.unscoped_for_tenant(tenant).find_or_initialize_by(project_code: "bench-10k")
      bid.assign_attributes(name: "10k Synthetic Bid", status: "open", tenant: tenant)
      bid.save!

      revision = bid.bid_revisions.order(:revision_number).last
      unless revision
        revision = bid.bid_revisions.create!(
          tenant: tenant,
          revision_number: 1,
          status: "draft",
          markup_pct: "0.12",
          spread_method: "pro_rata_cost",
          burden_snapshot: {
            "payroll_tax_pct" => "0.0765",
            "workers_comp_pct" => "0.0850",
            "union_fringe_per_hr" => "0",
            "ot_multiplier" => "1.5",
            "dt_multiplier" => "2.0"
          },
          bond_tiers: [],
          shift_calendars: {
            "default" => { "default_shift_hrs" => "8", "st_hrs_per_shift" => "8", "ot_hrs_per_shift" => "0" }
          }
        )

        target_activities = 10_000
        items = 200
        per_item = target_activities / items
        puts "Seeding #{items} items × #{per_item} activities…"

        items.times do |i|
          item = revision.bid_items.create!(
            tenant: tenant,
            owner_item_no: (i + 1).to_s,
            description: "Bench item #{i + 1}",
            qty: "100",
            unit: "CY",
            item_type: "direct",
            position: i
          )
          per_item.times do |j|
            activity = item.activities.create!(
              tenant: tenant,
              key: "a#{j}",
              description: "Activity #{j}",
              qty: "100",
              unit: "CY",
              calc_mode: "production",
              production_rate: "50",
              fleet_qty: "1",
              shift_calendar_key: "default",
              position: j
            )
            activity.activity_resources.create!(
              tenant: tenant,
              resource_code: "LABOR",
              resource_class: "labor",
              qty: "1",
              utilization_factor: "1",
              ownership_rate: "0",
              operating_rate: "45",
              standby_rate: "0",
              use_standby: false,
              position: 0
            )
          end
        end
      end

      count = revision.bid_items.joins(:activities).count
      puts "Activities present: #{Activity.unscoped_for_tenant(tenant).joins(:bid_item).where(bid_items: { bid_revision_id: revision.id }).count}"

      seconds = Benchmark.realtime { revision.recalculate! }
      summary = revision.reload.bid_summary
      puts format("recalculate! wall time: %.3fs", seconds)
      puts "total_bid_price=#{summary&.total_bid_price} direct_cost=#{summary&.direct_cost}"
      puts "PASS threshold note: target < 30s on laptop-class hardware for smoke; tune indexes if slower."
    end
  end
end
