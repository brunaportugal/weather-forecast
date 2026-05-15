class WeatherForecastService
  FORECAST_CACHE_TTL = 30.minutes

  class << self
    def get_forecast(search_mode: :zip, search_param: nil, country_code: nil)
      raise WeatherForecast::InvalidInput, "Country is required." if country_code.blank?
      raise WeatherForecast::InvalidInput, "Either zip code or city is required." if search_param.blank?

      cache_key = forecast_cache_key(search_mode, search_param, country_code)
      cached_data = Rails.cache.read(cache_key)

      if cached_data
        { data: cached_data, from_cache: true }
      else
        fresh_data = fetch_from_api(search_mode: search_mode, search_param: search_param, country_code: country_code)
        Rails.cache.write(cache_key, fresh_data, expires_in: FORECAST_CACHE_TTL)
        { data: fresh_data, from_cache: false }
      end
    end

    private

    def fetch_from_api(search_mode:, search_param:, country_code:)
      OpenWeatherService.current_weather(search_mode: search_mode, search_param: search_param, country_code: country_code)
    rescue StandardError => e
      raise WeatherForecast::ErrorMapper.from(e)
    end

    def forecast_cache_key(search_mode, search_param, country_code)
      country = country_code.to_s.strip.presence || "none"
      [ "weather_forecast", search_mode.to_s, search_param.to_s.strip, country ]
    end
  end
end
