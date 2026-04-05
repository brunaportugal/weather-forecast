class WeatherForecastController < ApplicationController
  UNITS = %w[standard metric imperial].freeze

  def show
    @search_mode = params[:search_mode].presence_in(%w[zip city]) || "zip"
    @zip_code = params[:zip_code].to_s.strip
    @city = params[:city].to_s.strip
    @country_code = params[:country_code].to_s.strip
    @units = params[:units].presence_in(UNITS) || "metric"
    @result = nil

    if @zip_code.present? || @city.present?
      @result = WeatherForecastService.get_forecast(
        zip_code: @zip_code.presence,
        city: @city.presence,
        country_code: @country_code.presence
      )
    end
  end
end
