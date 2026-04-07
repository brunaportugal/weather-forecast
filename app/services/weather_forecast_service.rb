class WeatherForecastService
  FORECAST_CACHE_TTL = 30.minutes
  OPEN_WEATHER_MAX_REQUESTS_PER_MINUTE = 60

  class << self
    def get_forecast(zip_code: nil, city: nil, country_code: nil)
      return { data: nil, error: "Country is required.", from_cache: false } if country_code.blank?

      search_mode, search_input =
        if city
          [ :city, city ]
        elsif zip_code
          [ :zip, zip_code ]
        else
          return { data: nil, error: "Either zip code or city is required.", from_cache: false }
        end

      cache_key = forecast_cache_key(search_mode, search_input, country_code)
      cached_data = Rails.cache.read(cache_key)

      if cached_data
        { data: cached_data, error: nil, from_cache: true }
      else
        begin
          fresh_data =
            case search_mode
            when :city then fetch_weather_by_city(search_input, country_code)
            when :zip then fetch_weather_by_zip(search_input, country_code)
            end
        rescue => e
          return { data: nil, error: OpenWeatherErrorMessage.for(e), from_cache: false }
        end

        Rails.cache.write(cache_key, fresh_data, expires_in: FORECAST_CACHE_TTL)
        { data: fresh_data, error: nil, from_cache: false }
      end
    end

    private

    def forecast_cache_key(search_mode, search_input, country_code)
      country_part = country_code.to_s.strip.presence || "none"
      primary_part = search_input.to_s.strip
      primary_part = primary_part.downcase if search_mode == :city
      [ "weather_forecast", search_mode.to_s, primary_part, country_part ]
    end

    def fetch_weather_by_zip(zip_code, country_code)
      enforce_open_weather_rate_limit!
      OpenWeather::Client.new(api_key: resolve_open_weather_api_key).current_weather(zip: zip_code, country: country_code)
    end

    def fetch_weather_by_city(city, country_code)
      enforce_open_weather_rate_limit!
      OpenWeather::Client.new(api_key: resolve_open_weather_api_key).current_weather(city: city, country: country_code)
    end

    def enforce_open_weather_rate_limit!
      bucket = Time.current.to_i / 60
      key = [ "open_weather_api", "rpm", bucket ]
      count = Rails.cache.increment(key, 1, expires_in: 2.minutes)
      return if count.nil?

      raise OpenWeatherErrorMessage::RateLimited if count > OPEN_WEATHER_MAX_REQUESTS_PER_MINUTE
    end

    def resolve_open_weather_api_key
      Rails.application.credentials.dig(:open_weather_api_key).to_s.strip
    end
  end
end
