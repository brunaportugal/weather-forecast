class OpenWeatherService
  MAX_REQUESTS_PER_MINUTE = 60

  class << self
    def current_weather(search_mode:, search_param:, country_code:)
      enforce_rate_limit!
      query = {
        search_mode => search_param,
        country: country_code
      }
      OpenWeather::Client.new(api_key: resolve_api_key).current_weather(**query)
    end

    private

    def enforce_rate_limit!
      bucket = Time.current.to_i / 60
      key = [ "open_weather_api", "rpm", bucket ]
      count = Rails.cache.increment(key, 1, expires_in: 2.minutes)
      return if count.nil?

      raise OpenWeatherErrorMessage::RateLimited if count > MAX_REQUESTS_PER_MINUTE
    end

    def resolve_api_key
      from_credentials = Rails.application.credentials.dig(:open_weather_api_key).to_s.strip.presence
      from_credentials || ENV.fetch("OPENWEATHER_API_KEY", "").to_s.strip.presence || ""
    end
  end
end
