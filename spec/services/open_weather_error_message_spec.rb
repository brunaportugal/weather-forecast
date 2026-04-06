require "rails_helper"

RSpec.describe OpenWeatherErrorMessage do
  it "maps 404 to location guidance (not Faraday's include_request fallback)" do
    exc = Faraday::ResourceNotFound.new(
      status: 404,
      headers: {},
      body: '{"cod":"404","message":"city not found"}'
    )

    msg = described_class.for(exc)

    expect(msg).to include("couldn't find the weather")
    expect(msg).to include("OpenWeather uses this response")
    expect(msg).not_to include("include_request")
  end

  it "maps 500-class responses to server guidance" do
    exc = OpenWeather::Errors::Fault.new(
      status: 503,
      headers: {},
      body: { "message" => "error" }
    )

    msg = described_class.for(exc)

    expect(msg).to include("temporarily unavailable")
  end

  it "maps 429 to rate limit guidance" do
    exc = Faraday::TooManyRequestsError.new(
      status: 429,
      headers: {},
      body: ""
    )

    expect(described_class.for(exc)).to include("Too many requests")
  end

  it "maps connection failures to a network message" do
    exc = Faraday::ConnectionFailed.new("Connection refused")

    expect(described_class.for(exc)).to include("couldn't reach")
  end

  it "uses a generic line when the message is only Faraday's include_request fallback" do
    exc = StandardError.new(
      "the server responded with status 418 - method and url are not available due to include_request: false " \
      "on Faraday::Response::RaiseError middleware"
    )

    expect(described_class.for(exc)).to eq("Something went wrong while loading the weather. Please try again.")
  end
end
