require "rails_helper"

RSpec.describe WeatherForecast::ErrorMapper do
  subject(:map) { described_class.from(exception) }

  context "with a 404 response" do
    let(:exception) do
      Faraday::ResourceNotFound.new(status: 404, headers: {}, body: '{"cod":"404","message":"city not found"}')
    end

    it { is_expected.to be_a(WeatherForecast::NotFound) }

    it "includes the location hint in the message" do
      expect(map.message).to include("couldn't find the weather")
      expect(map.message).to include("OpenWeather uses this response")
    end
  end

  context "with a 5xx response" do
    let(:exception) do
      OpenWeather::Errors::Fault.new(status: 503, headers: {}, body: { "message" => "error" })
    end

    it { is_expected.to be_a(WeatherForecast::ServerError) }
    it { expect(map.message).to include("temporarily unavailable") }
  end

  context "with an HTTP 429 response" do
    let(:exception) do
      Faraday::TooManyRequestsError.new(status: 429, headers: {}, body: "")
    end

    it { is_expected.to be_a(WeatherForecast::RateLimited) }
    it { expect(map.message).to include("Too many requests") }
  end

  context "with a connection failure" do
    let(:exception) { Faraday::ConnectionFailed.new("Connection refused") }

    it { is_expected.to be_a(WeatherForecast::ConnectionError) }
    it { expect(map.message).to include("couldn't reach") }
  end

  context "with a timeout" do
    let(:exception) { Faraday::TimeoutError.new("execution expired") }

    it { is_expected.to be_a(WeatherForecast::TimeoutError) }
    it { expect(map.message).to include("took too long") }
  end

  context "with a 401 response" do
    let(:exception) { Faraday::UnauthorizedError.new(status: 401, headers: {}, body: "") }

    it { is_expected.to be_a(WeatherForecast::AuthError) }
    it { expect(map.message).to include("API key was rejected") }
  end

  context "with a generic exception whose message is only Faraday's include_request fallback" do
    let(:exception) do
      StandardError.new(
        "the server responded with status 418 - method and url are not available due to include_request: false " \
        "on Faraday::Response::RaiseError middleware"
      )
    end

    it { is_expected.to be_a(WeatherForecast::UnknownError) }
    it { expect(map.message).to eq("Something went wrong while loading the weather. Please try again.") }
  end
end
