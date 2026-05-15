class WeatherForecastService
  FORECAST_CACHE_TTL = 30.minutes

  class << self
    def get_forecast(search_mode: :zip, search_param: nil, country_code: nil)
      return { data: nil, error: "Country is required.", from_cache: false } if country_code.blank?
      return { data: nil, error: "Either zip code or city is required.", from_cache: false } if search_param.blank?

      cache_key = forecast_cache_key(search_mode, search_param, country_code)
      cached_data = Rails.cache.read(cache_key)

      if cached_data
        { data: cached_data, error: nil, from_cache: true }
      else
        begin
          fresh_data = OpenWeatherService.current_weather(search_mode: search_mode, search_param: search_param, country_code: country_code)
        rescue StandardError => e
          return { data: nil, error: OpenWeatherErrorMessage.for(e), from_cache: false }
        end

        Rails.cache.write(cache_key, fresh_data, expires_in: FORECAST_CACHE_TTL)
        { data: fresh_data, error: nil, from_cache: false }
      end
    end

    private

    def forecast_cache_key(search_mode, search_param, country_code)
      country = country_code.to_s.strip.presence || "none"
      [ "weather_forecast", search_mode.to_s, search_param.to_s.strip, country ]
    end
  end
end
