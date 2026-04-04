class WeatherForecastService
  def self.get_forecast(zip_code, country_code = nil)
    weather_data = fetch_weather_data(zip_code, country_code)
    { data: weather_data, error: nil }
    rescue => e
      { data: nil, error: e.message }
  end

  private

  def self.fetch_weather_data(zip_code, country_code)
    api_key = resolve_open_weather_api_key

    OpenWeather::Client.new(api_key: api_key).current_weather(zip: zip_code, country: country_code)
  end

  def self.resolve_open_weather_api_key
    Rails.application.credentials.dig(:open_weather_api_key).to_s.strip
  end
end
