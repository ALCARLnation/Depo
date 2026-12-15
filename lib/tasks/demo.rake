# frozen_string_literal: true

namespace :demo do
  desc "Seed idempotent Front Range Heavy Civil demo tenant (safe to re-run)"
  task seed: :environment do
    Seeds::DemoWorkspace.call!
  end
end
