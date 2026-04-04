require "vcr"
require "uri"
require "rack/utils"

VCR.configure do |config|
  config.cassette_library_dir = Rails.root.join("spec/fixtures/vcr_cassettes")
  config.hook_into :webmock
  config.allow_http_connections_when_no_cassette = false
  config.filter_sensitive_data("<OPENWEATHER_API_KEY>") do
    ENV["OPENWEATHER_API_KEY"].presence ||
      Rails.application.credentials.dig(:open_weather_api_key).to_s.strip.presence ||
      "test_openweather_key_placeholder"
  end

  # Faraday may order query params differently (CI vs local).
  # The OpenWeather client may add optional params (e.g. units, lang) not present on the recorded cassette.
  config.register_request_matcher :openweather_uri do |req1, req2|
    u1 = URI(req1.uri)
    u2 = URI(req2.uri)
    next false unless u1.scheme == u2.scheme && u1.host == u2.host && u1.path == u2.path

    h1 = Rack::Utils.parse_query(u1.query.to_s)
    h2 = Rack::Utils.parse_query(u2.query.to_s)
    next true if h1 == h2

    if h1.size <= h2.size
      h1.all? { |key, val| h2[key] == val }
    else
      h2.all? { |key, val| h1[key] == val }
    end
  end

  config.default_cassette_options = {
    record: ENV.fetch("VCR_RECORD_MODE", "once").to_sym,
    match_requests_on: %i[method openweather_uri]
  }
end

require "webmock/rspec"
