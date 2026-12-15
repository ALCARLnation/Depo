# frozen_string_literal: true

class Current < ActiveSupport::CurrentAttributes
  attribute :session
  attribute :tenant

  def user
    session&.user
  end

  def user=(user)
    # Convenience for tests/seeds; prefer setting session in request cycle.
    self.session = user&.sessions&.order(created_at: :desc)&.first
  end
end
