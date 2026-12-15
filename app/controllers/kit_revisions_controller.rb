# frozen_string_literal: true

class KitRevisionsController < ApplicationController
  def index
    @kit_revisions = KitRevision.order(version: :desc)
  end

  def show
    @kit_revision = KitRevision.find(params[:id])
  end
end
