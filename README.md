# Weather forecast

The `weather-forecast` app is a lightweight Rails application that lets a user look up the **current weather** by **zip code or city name**, together with a **country**. There is no application database: forecasts are fetched from the OpenWeather API and **cached in Redis for 30 minutes**. When a response is served from cache, the UI shows a **“Cached”** badge.

To access it in production: https://weather-forecast.fly.dev/

## Approach

1. **Input:** A single GET form collects search mode (zip vs city), the zip code or city string, a country code, and temperature units (Kelvin / Celsius / Fahrenheit).

2. **Request flow:** `WeatherForecastController#show` passes normalized parameters to `WeatherForecastService.get_forecast`. The service implements **cache-aside**: it builds a cache key, reads from `Rails.cache`, and on a miss calls the OpenWeather **current weather** endpoint via the `open-weather-ruby-client` gem, then writes the result with `expires_in: 30.minutes`. The return value always includes `from_cache: true | false` so the view can show whether data came from Redis or not.

3. **Operational safeguards:** A lightweight **per-minute request cap** for outbound OpenWeather calls is enforced using the same Redis-backed cache (rolling minute buckets), reducing the risk of burning through API quota.

4. **Configuration:** Development uses Redis only when caching is turned on (`bin/rails dev:cache`). Production uses `redis_cache_store` with `REDIS_CACHE_URL` (default `redis://localhost:6379/0`). The OpenWeather API key is read from Rails credentials (`open_weather_api_key`) if set, otherwise from the environment variable `OPENWEATHER_API_KEY`.

## Rationale
- **`open-weather-ruby-client`:** Wraps the official Current Weather API with a clear Ruby client, so parsing and query shapes stay aligned with OpenWeather. 
- **`Rails.cache` + `redis_cache_store`:** Gives a **30-minute TTL** in one place. Keys include search mode, city or zip, and country.
- **Country required:** OpenWeather needs country context for zip and many city queries. The UI uses a single dropdown/combobox rather than a free-text field for better UX.
- **`countries` gem:** Provides up-to-date ISO-3166 metadata, flags, and sorting without maintaining a static country list in the repo.
- **VCR + WebMock:** Service specs replay recorded HTTP from `spec/fixtures/vcr_cassettes` instead of calling OpenWeather on every run, so CI stays fast and offline. The real API key is redacted in those files. A custom URI matcher accepts simple query-string differences (param order or optional client params) so playback stays stable across environments.
  - **Re-record by deleting cassettes:** From the project root, remove the YAML you want replaced (for example `rm spec/fixtures/vcr_cassettes/open_weather_*.yml`, or delete a single file). Ensure `OPENWEATHER_API_KEY` is set (`.env` or credentials: see **Running locally**). Then run `bin/rspec spec/services/weather_forecast_service_spec.rb`.
  - **Re-record without deleting:** Run `VCR_RECORD_MODE=all bin/rspec spec/services/weather_forecast_service_spec.rb` to overwrite existing cassettes, or `VCR_RECORD_MODE=new_episodes bin/rspec spec/services/weather_forecast_service_spec.rb` to append new HTTP exchanges.

## Running locally

- `bundle install` — install dependencies  
- **OpenWeather API key** — Get a key from [OpenWeather](https://openweathermap.org/api). Set either `open_weather_api_key` in Rails [encrypted credentials](https://guides.rubyonrails.org/security.html#custom-credentials) **or** `OPENWEATHER_API_KEY` in the environment. For local development without editing credentials, create a `.env` file (gitignored) with `OPENWEATHER_API_KEY=your_key` (`dotenv-rails` loads it automatically). 
- `bin/rails dev:cache` — enable caching in development  
- `redis-server` — start Redis (must match `REDIS_CACHE_URL` if you override it)  
- `bin/dev` — run the app  
- Open [http://localhost:3000/](http://localhost:3000/)

## Tests

- `bin/rspec`
