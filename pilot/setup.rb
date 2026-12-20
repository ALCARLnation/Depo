# frozen_string_literal: true

require "io/console"
require "uri"

def answer(prompt, secret: false)
  print "#{prompt} "
  $stdout.flush
  value = secret && $stdin.tty? ? $stdin.noecho(&:gets) : $stdin.gets
  puts if secret
  abort "Setup cancelled. Run install again." unless value
  value.chomp
end

name = answer("Company name?").strip
email = answer("Owner email?").strip
abort "Enter a company and valid email." unless name.present? && email.match?(URI::MailTo::EMAIL_REGEXP)
password = answer("Create owner password (12+ characters, maximum 72 bytes)", secret: true)
abort "Invalid length." if password.strip.length < 12 || password.bytesize > 72
abort "Passwords differ." unless password == answer("Repeat password", secret: true)
hide = answer("Hide standby rates in the estimate grid? [y/N]").casecmp?("y")
abort "Publication cancelled." unless answer("Publish Default Civil Kit with example rates for review? [y/N]").casecmp?("y")

Tenancy::Rls.create_personal_company!(name) do |tenant|
  owner = User.create!(tenant: tenant, name: "Owner", email_address: email, password: password, role: "owner")
  WorkspaceProfile.create!(tenant: tenant, scope: "company", settings: { "hidden_columns" => hide ? [ "standby_rate" ] : [] })
  Seeds::DefaultCivilKit.seed!(tenant: tenant, published_by: owner)
end
puts "Sign in with company slug personal. Review the starter rates before bidding."
