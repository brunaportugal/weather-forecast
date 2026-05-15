class WeatherForecastController < ApplicationController
  rescue_from WeatherForecast::Error, with: :handle_weather_error

  UNITS = %w[standard metric imperial].freeze
  SEARCH_MODES = {
    zip: :zip_code,
    city: :city
  }

  def show
    @search_mode = params[:search_mode]&.to_sym || :zip
    @search_param = params[SEARCH_MODES[@search_mode]]
    @country_code = params[:country_code].to_s.strip
    @units = params[:units].presence_in(UNITS) || "metric"
    @result = nil

    if params[:commit].present?
      @result = WeatherForecastService.get_forecast(search_mode: @search_mode, search_param: @search_param, country_code: @country_code)
    end
  end

  private

  def handle_weather_error(exception)
    @error = exception.message
    render :show
  end
end
