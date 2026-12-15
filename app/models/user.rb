# frozen_string_literal: true

class User < ApplicationRecord
  ROLES = %w[owner admin estimator viewer].freeze

  has_secure_password
  belongs_to :tenant
  has_many :sessions, dependent: :destroy
  has_many :created_agent_tokens, class_name: "AgentToken", foreign_key: :created_by_user_id, inverse_of: :created_by_user, dependent: :restrict_with_exception

  validates :name, presence: true
  validates :email_address, presence: true, uniqueness: { scope: :tenant_id }
  validates :role, presence: true, inclusion: { in: ROLES }

  normalizes :email_address, with: ->(e) { e.strip.downcase }

  scope :admins, -> { where(role: %w[owner admin]) }

  def owner? = role == "owner"
  def admin? = role.in?(%w[owner admin])
  def estimator? = role == "estimator"
  def viewer? = role == "viewer"

  def can_manage_agent_connector?
    admin?
  end

  def can_approve_kit_changes?
    admin?
  end
end
