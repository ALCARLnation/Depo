class ApplicationController < ActionController::Base
  include Authentication
  before_action :validate_path_ids
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  private

  def validate_path_ids
    request.path_parameters.each do |key, value|
      EstimateInput.id(value) if key.to_s == "id" || key.to_s.end_with?("_id")
    end
  rescue ArgumentError
    head :not_found
  end

  def require_estimator!
    return if Current.user&.estimate_writer?

    redirect_to root_path, alert: "Estimator access required."
  end

  # Reload before checking status. Exceptions must leave this block before
  # controllers turn them into error responses, so partial writes roll back.
  def write_draft
    @revision.with_lock(requires_new: true) do
      raise Bids::FrozenError, "revision is frozen" unless @revision.draft? && !@revision.frozen?

      yield
    end
  end
end
