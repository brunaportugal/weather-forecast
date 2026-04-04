class WeatherForecastService
  FORECAST_CACHE_TTL = 30.minutes

  def self.get_forecast(zip_code, country_code = nil)
    cache_key = forecast_cache_key(zip_code, country_code)
    cached_data = Rails.cache.read(cache_key)

    if cached_data
      { data: cached_data, error: nil, from_cache: true }
    else
      begin
        fresh_data = fetch_weather_data(zip_code, country_code)
      rescue => e
        return { data: nil, error: e.message, from_cache: false }
      end

      Rails.cache.write(cache_key, fresh_data, expires_in: FORECAST_CACHE_TTL)
      { data: fresh_data, error: nil, from_cache: false }
    end
  end

  private

  def self.forecast_cache_key(zip_code, country_code)
    [ "weather_forecast", zip_code.to_s, country_code.to_s.presence || "none" ]
  end

  def self.fetch_weather_data(zip_code, country_code)
    api_key = resolve_open_weather_api_key

    OpenWeather::Client.new(api_key: api_key).current_weather(zip: zip_code, country: country_code)
  end

  def self.resolve_open_weather_api_key
    Rails.application.credentials.dig(:open_weather_api_key).to_s.strip
  end
end
