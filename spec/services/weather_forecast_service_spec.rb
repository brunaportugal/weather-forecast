require "rails_helper"

RSpec.describe WeatherForecastService do
  OPENWEATHER_PATH_PATTERN = %r{api\.openweathermap\.org/data/2\.5/weather}

  class StubCurrentWeather
    attr_reader :name

    def initialize(name)
      @name = name
    end
  end

  class StubOpenWeatherClient
    def initialize(payload)
      @payload = payload
    end

    def current_weather(*)
      @payload
    end
  end

  around do |example|
    original_cache = Rails.cache
    Rails.cache = ActiveSupport::Cache::MemoryStore.new
    example.run
  ensure
    Rails.cache = original_cache
  end

  describe ".resolve_open_weather_api_key" do
    after { ENV.delete("OPENWEATHER_API_KEY") }

    it "uses credentials when present" do
      allow(Rails.application.credentials).to receive(:dig).with(:open_weather_api_key).and_return("from_credentials")
      ENV["OPENWEATHER_API_KEY"] = "from_env"

      expect(described_class.send(:resolve_open_weather_api_key)).to eq("from_credentials")
    end

    it "falls back to OPENWEATHER_API_KEY when credential is blank" do
      allow(Rails.application.credentials).to receive(:dig).with(:open_weather_api_key).and_return(nil)
      ENV["OPENWEATHER_API_KEY"] = "  from_env  "

      expect(described_class.send(:resolve_open_weather_api_key)).to eq("from_env")
    end
  end

  it "calls OpenWeather once, then returns cached result" do
    VCR.use_cassette("open_weather_current_weather") do
      first = described_class.get_forecast(zip_code: "10407", country_code: "DE")
      expect(first[:error]).to be_nil
      expect(first[:from_cache]).to be false
      expect(first[:data].name).to be_present

      second = described_class.get_forecast(zip_code: "10407", country_code: "DE")
      expect(second[:error]).to be_nil
      expect(second[:from_cache]).to be true
      expect(second[:data].name).to eq(first[:data].name)
    end
  end

  it "returns an error when the API responds with 404" do
    VCR.use_cassette("open_weather_not_found") do
      result = described_class.get_forecast(zip_code: "00000", country_code: "US")

      expect(result[:data]).to be_nil
      expect(result[:error]).to include("couldn't find the weather")
      expect(result[:error]).not_to include("include_request")
      expect(result[:from_cache]).to be false
    end
  end

  it "does not cache failed API responses, so the next call hits the API again" do
    VCR.use_cassette("open_weather_not_found", allow_playback_repeats: true) do
      2.times { described_class.get_forecast(zip_code: "00000", country_code: "US") }

      expect(WebMock).to have_requested(:get, OPENWEATHER_PATH_PATTERN).with(
        query: hash_including("zip" => "00000,US")
      ).twice
    end
  end

  it "keeps separate cache entries per zip (and country) pair" do
    VCR.use_cassette("open_weather_two_cities", allow_playback_repeats: true) do
      berlin = described_class.get_forecast(zip_code: "10407", country_code: "DE")
      munich = described_class.get_forecast(zip_code: "80331", country_code: "DE")
      berlin_again = described_class.get_forecast(zip_code: "10407", country_code: "DE")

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
      result = described_class.get_forecast(city: "Berlin", country_code: "DE")

      expect(result[:error]).to be_nil
      expect(result[:from_cache]).to be false
      expect(result[:data].name).to eq("Berlin")
    end
  end

  it "returns a clear error when city is given without country" do
    result = described_class.get_forecast(city: "Paris", country_code: "")

    expect(result[:data]).to be_nil
    expect(result[:error]).to eq("Country is required.")
    expect(result[:from_cache]).to be false
  end

  it "returns a clear error when zip is given without country" do
    result = described_class.get_forecast(zip_code: "94102", country_code: "")

    expect(result[:data]).to be_nil
    expect(result[:error]).to eq("Country is required.")
    expect(result[:from_cache]).to be false
  end

  it "returns a rate limit error after the configured number of API calls in the same minute" do
    stub_const("#{described_class}::OPEN_WEATHER_MAX_REQUESTS_PER_MINUTE", 3)
    payload = StubCurrentWeather.new("Stub")
    client = StubOpenWeatherClient.new(payload)
    allow(OpenWeather::Client).to receive(:new).with(api_key: "test").and_return(client)
    allow(described_class).to receive(:resolve_open_weather_api_key).and_return("test")

    distinct_zip_codes = %w[20000 20001 20002]

    distinct_zip_codes.each do |zip_code|
      result = described_class.get_forecast(zip_code: zip_code, country_code: "US")
      expect(result[:error]).to be_nil
      expect(result[:from_cache]).to be false
    end

    blocked = described_class.get_forecast(zip_code: "20003", country_code: "US")
    expect(blocked[:data]).to be_nil
    expect(blocked[:error]).to include("Too many requests")
    expect(blocked[:from_cache]).to be false
    expect(OpenWeather::Client).to have_received(:new).exactly(3).times
  end
end
