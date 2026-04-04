class WeatherForecastController < ApplicationController
  def show
    @zip_code = params[:zip_code].to_s.strip
    @country_code = params[:country_code].to_s.strip
    @result = nil

    if @zip_code.present?
      @result = WeatherForecastService.get_forecast(@zip_code, @country_code.presence)
    end
  end
end
