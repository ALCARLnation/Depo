# frozen_string_literal: true

namespace :demo do
  desc "Seed idempotent Front Range Heavy Civil demo tenant (safe to re-run)"
  task seed: :environment do
    abort "Demo seed disabled in production" if Rails.env.production?
    Seeds::DemoWorkspace.call!
  end
end
