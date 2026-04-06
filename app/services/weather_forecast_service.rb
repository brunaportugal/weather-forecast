class WeatherForecastService
  FORECAST_CACHE_TTL = 30.minutes

  def self.get_forecast(zip_code: nil, city: nil, country_code: nil)
    return { data: nil, error: "Country is required.", from_cache: false } if country_code.blank?

    mode, primary =
      if city
        [ :city, city ]
      elsif zip_code
        [ :zip, zip_code ]
      else
        return { data: nil, error: "Either ZIP code or city is required.", from_cache: false }
      end

    cache_key = forecast_cache_key(mode, primary, country_code)
    cached_data = Rails.cache.read(cache_key)

    if cached_data
      { data: cached_data, error: nil, from_cache: true }
    else
      begin
        fresh_data = case mode
        when :city then fetch_weather_by_city(primary, country_code)
        when :zip then fetch_weather_by_zip(primary, country_code)
        end
      rescue => e
        return { data: nil, error: OpenWeatherErrorMessage.for(e), from_cache: false }
      end

      Rails.cache.write(cache_key, fresh_data, expires_in: FORECAST_CACHE_TTL)
      { data: fresh_data, error: nil, from_cache: false }
    end
  end

  private

  def self.forecast_cache_key(mode, primary, country_code)
    country_part = country_code.to_s.strip.presence || "none"
    primary_part = primary.to_s.strip
    primary_part = primary_part.downcase if mode == :city
    [ "weather_forecast", mode.to_s, primary_part, country_part ]
  end

  def self.fetch_weather_by_zip(zip_code, country_code)
    api_key = resolve_open_weather_api_key
    OpenWeather::Client.new(api_key: api_key).current_weather(zip: zip_code, country: country_code)
  end

  def self.fetch_weather_by_city(city, country_code)
    api_key = resolve_open_weather_api_key
    OpenWeather::Client.new(api_key: api_key).current_weather(city: city, country: country_code)
  end

  def self.resolve_open_weather_api_key
    Rails.application.credentials.dig(:open_weather_api_key).to_s.strip
  end
end
