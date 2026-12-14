# frozen_string_literal: true

class AlertsJsonController < ApplicationController
  skip_before_action :menu_items
  
  def index
    @alertsJson = AlertsJson.first
    respond_to do |format|
      format.json { render json: @alertsJson.message }
    end
  end
end
