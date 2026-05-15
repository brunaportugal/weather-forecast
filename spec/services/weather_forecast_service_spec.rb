require "rails_helper"

RSpec.describe WeatherForecastService do
  OPENWEATHER_PATH_PATTERN = %r{api\.openweathermap\.org/data/2\.5/weather}

  around do |example|
    original_cache = Rails.cache
    Rails.cache = ActiveSupport::Cache::MemoryStore.new
    example.run
  ensure
    Rails.cache = original_cache
  end

  it "calls OpenWeather once, then returns cached result" do
    VCR.use_cassette("open_weather_current_weather") do
      first = described_class.get_forecast(search_mode: :zip, search_param: "10407", country_code: "DE")
      expect(first[:from_cache]).to be false
      expect(first[:data].name).to be_present

      second = described_class.get_forecast(search_mode: :zip, search_param: "10407", country_code: "DE")
      expect(second[:from_cache]).to be true
      expect(second[:data].name).to eq(first[:data].name)
    end
  end

  it "raises NotFound when the API responds with 404" do
    VCR.use_cassette("open_weather_not_found") do
      expect {
        described_class.get_forecast(search_mode: :zip, search_param: "00000", country_code: "US")
      }.to raise_error(WeatherForecast::NotFound, /couldn't find the weather/)
    end
  end

  it "does not cache failed API responses, so the next call hits the API again" do
    VCR.use_cassette("open_weather_not_found", allow_playback_repeats: true) do
      2.times do
        described_class.get_forecast(search_mode: :zip, search_param: "00000", country_code: "US")
      rescue WeatherForecast::Error
        # expected
      end

      expect(WebMock).to have_requested(:get, OPENWEATHER_PATH_PATTERN).with(
        query: hash_including("zip" => "00000,US")
      ).twice
    end
  end

  it "keeps separate cache entries per zip (and country) pair" do
    VCR.use_cassette("open_weather_two_cities", allow_playback_repeats: true) do
      berlin = described_class.get_forecast(search_mode: :zip, search_param: "10407", country_code: "DE")
      munich = described_class.get_forecast(search_mode: :zip, search_param: "80331", country_code: "DE")
      berlin_again = described_class.get_forecast(search_mode: :zip, search_param: "10407", country_code: "DE")

      expect(berlin[:from_cache]).to be false
      expect(munich[:from_cache]).to be false
      expect(berlin_again[:from_cache]).to be true

      expect(berlin[:data].name).to eq("Berlin")
      expect(munich[:data].name).to eq("München")
      expect(berlin_again[:data].name).to eq("Berlin")

      expect(WebMock).to have_requested(:get, OPENWEATHER_PATH_PATTERN).twice
    end
  end

  it "fetches by city and country without using zip" do
    VCR.use_cassette("open_weather_city_berlin") do
      result = described_class.get_forecast(search_mode: :city, search_param: "Berlin", country_code: "DE")

      expect(result[:from_cache]).to be false
      expect(result[:data].name).to eq("Berlin")
    end
  end

  it "raises InvalidInput when city is given without country" do
    expect {
      described_class.get_forecast(search_mode: :city, search_param: "Paris", country_code: "")
    }.to raise_error(WeatherForecast::InvalidInput, "Country is required.")
  end

  it "raises InvalidInput when zip is given without country" do
    expect {
      described_class.get_forecast(search_mode: :zip, search_param: "94102", country_code: "")
    }.to raise_error(WeatherForecast::InvalidInput, "Country is required.")
  end

  it "surfaces a rate limit error raised by OpenWeatherService" do
    allow(OpenWeatherService).to receive(:current_weather).and_raise(WeatherForecast::RateLimited)

    expect {
      described_class.get_forecast(search_mode: :zip, search_param: "10407", country_code: "DE")
    }.to raise_error(WeatherForecast::RateLimited, /Too many requests/)
  end
end
