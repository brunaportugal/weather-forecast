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
      first = described_class.get_forecast("10407", "DE")
      expect(first[:error]).to be_nil
      expect(first[:from_cache]).to be false
      expect(first[:data].name).to be_present

      second = described_class.get_forecast("10407", "DE")
      expect(second[:error]).to be_nil
      expect(second[:from_cache]).to be true
      expect(second[:data].name).to eq(first[:data].name)
    end
  end

  it "returns an error when the API responds with 404" do
    VCR.use_cassette("open_weather_not_found") do
      result = described_class.get_forecast("00000", "US")

      expect(result[:data]).to be_nil
      expect(result[:error]).to be_present
      expect(result[:from_cache]).to be false
    end
  end

  it "does not cache failed API responses, so the next call hits the API again" do
    VCR.use_cassette("open_weather_not_found", allow_playback_repeats: true) do
      2.times { described_class.get_forecast("00000", "US") }

      expect(WebMock).to have_requested(:get, OPENWEATHER_PATH_PATTERN).with(
        query: hash_including("zip" => "00000,US")
      ).twice
    end
  end

  it "keeps separate cache entries per zip (and country) pair" do
    # If a 3rd HTTP happens (e.g. cache read quirk), replay the Berlin interaction again.
    VCR.use_cassette("open_weather_two_cities", allow_playback_repeats: true) do
      berlin = described_class.get_forecast("10407", "DE")
      munich = described_class.get_forecast("80331", "DE")
      berlin_again = described_class.get_forecast("10407", "DE")

      expect(berlin[:from_cache]).to be false
      expect(munich[:from_cache]).to be false
      expect(berlin_again[:from_cache]).to be true

      expect(berlin[:data].name).to eq("Berlin")
      expect(munich[:data].name).to eq("Munich")
      expect(berlin_again[:data].name).to eq("Berlin")

      expect(WebMock).to have_requested(:get, OPENWEATHER_PATH_PATTERN).twice
    end
  end
end
