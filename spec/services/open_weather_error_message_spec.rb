require "rails_helper"

RSpec.describe OpenWeatherErrorMessage do
  it "maps 404 to location error message" do
    exception = Faraday::ResourceNotFound.new(
      status: 404,
      headers: {},
      body: '{"cod":"404","message":"city not found"}'
    )

    message = described_class.for(exception)

    expect(message).to include("couldn't find the weather")
    expect(message).to include("OpenWeather uses this response")
    expect(message).not_to include("include_request")
  end

  it "maps 500-class responses to server error message" do
    exception = OpenWeather::Errors::Fault.new(
      status: 503,
      headers: {},
      body: { "message" => "error" }
    )

    message = described_class.for(exception)

    expect(message).to include("temporarily unavailable")
  end

  it "maps 429 to rate limit error message" do
    exception = Faraday::TooManyRequestsError.new(
      status: 429,
      headers: {},
      body: ""
    )

    expect(described_class.for(exception)).to include("Too many requests")
  end

  it "maps app-enforced rate limits to the same error message as HTTP 429" do
    expect(described_class.for(described_class::RateLimited.new)).to include("Too many requests")
  end

  it "maps connection failures to a network error message" do
    exception = Faraday::ConnectionFailed.new("Connection refused")

    expect(described_class.for(exception)).to include("couldn't reach")
  end

  it "uses a generic error message when the message is only Faraday's include_request fallback" do
    exception = StandardError.new(
      "the server responded with status 418 - method and url are not available due to include_request: false " \
      "on Faraday::Response::RaiseError middleware"
    )

    expect(described_class.for(exception)).to eq("Something went wrong while loading the weather. Please try again.")
  end
end
