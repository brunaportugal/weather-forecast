require "rails_helper"

RSpec.describe OpenWeatherService do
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

  describe ".resolve_api_key" do
    after { ENV.delete("OPENWEATHER_API_KEY") }

    it "uses credentials when present" do
      allow(Rails.application.credentials).to receive(:dig).with(:open_weather_api_key).and_return("from_credentials")
      ENV["OPENWEATHER_API_KEY"] = "from_env"

      expect(described_class.send(:resolve_api_key)).to eq("from_credentials")
    end

    it "falls back to OPENWEATHER_API_KEY when credential is blank" do
      allow(Rails.application.credentials).to receive(:dig).with(:open_weather_api_key).and_return(nil)
      ENV["OPENWEATHER_API_KEY"] = "  from_env  "

      expect(described_class.send(:resolve_api_key)).to eq("from_env")
    end
  end

  describe ".current_weather" do
    before do
      payload = StubCurrentWeather.new("Berlin")
      client = StubOpenWeatherClient.new(payload)
      allow(OpenWeather::Client).to receive(:new).with(api_key: "test").and_return(client)
      allow(described_class).to receive(:resolve_api_key).and_return("test")
    end

    it "fetches by city" do
      result = described_class.current_weather(search_mode: :city, search_param: "Berlin", country_code: "DE")
      expect(result.name).to eq("Berlin")
    end

    it "fetches by zip code" do
      result = described_class.current_weather(search_mode: :zip, search_param: "10407", country_code: "DE")
      expect(result.name).to eq("Berlin")
    end

    it "raises RateLimited after exceeding the request cap within one minute" do
      stub_const("#{described_class}::MAX_REQUESTS_PER_MINUTE", 3)

      3.times { described_class.current_weather(search_mode: :city, search_param: "Berlin", country_code: "DE") }

      expect {
        described_class.current_weather(search_mode: :city, search_param: "Berlin", country_code: "DE")
      }.to raise_error(OpenWeatherErrorMessage::RateLimited)
    end

    it "does not raise when count cannot be read from cache" do
      allow(Rails.cache).to receive(:increment).and_return(nil)

      expect { described_class.current_weather(search_mode: :city, search_param: "Berlin", country_code: "DE") }.not_to raise_error
    end
  end
end
