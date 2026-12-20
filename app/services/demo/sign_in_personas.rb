# frozen_string_literal: true

module Demo
  # Personas for the demo-civil sign-in page when that tenant exists (after db:seed / demo:seed).
  class SignInPersonas
    Persona = Struct.new(:label, :email, :role, :hint, keyword_init: true)

    PERSONAS = [
      Persona.new(
        label: "Estimator",
        email: Seeds::DemoWorkspace::ESTIMATOR_EMAIL,
        role: "estimator",
        hint: "Grid, Assist, quotes, freeze"
      ),
      Persona.new(
        label: "Admin (owner)",
        email: Seeds::DemoWorkspace::ADMIN_EMAIL,
        role: "owner",
        hint: "Kit upgrade, DiffSet, Audit, Agent Connector"
      ),
      Persona.new(
        label: "Executive (viewer)",
        email: Seeds::DemoWorkspace::VIEWER_EMAIL,
        role: "viewer",
        hint: "Read-only bids + margins"
      )
    ].freeze

    def self.available?
      !Rails.env.production? && Tenancy::Rls.from_slug(Seeds::DemoWorkspace::TENANT_SLUG).present?
    end

    def self.tenant_slug
      Seeds::DemoWorkspace::TENANT_SLUG
    end

    def self.password
      Seeds::DemoWorkspace::PASSWORD
    end

    def self.all
      return [] unless available?

      PERSONAS
    end
  end
end
