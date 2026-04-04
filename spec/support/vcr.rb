require "vcr"

VCR.configure do |config|
  config.cassette_library_dir = Rails.root.join("spec/fixtures/vcr_cassettes")
  config.hook_into :webmock
  config.allow_http_connections_when_no_cassette = false
  config.filter_sensitive_data("<OPENWEATHER_API_KEY>") do
    ENV["OPENWEATHER_API_KEY"].presence ||
      Rails.application.credentials.dig(:open_weather_api_key).to_s.strip.presence ||
      "test_openweather_key_placeholder"
  end
  config.default_cassette_options = {
    record: ENV.fetch("VCR_RECORD_MODE", "once").to_sym,
    match_requests_on: %i[method uri]
  }
end

require "webmock/rspec"
