require_relative "boot"

require "rails"
# No Active Record, Active Storage, Action Mailbox, or Action Text (no DB needed).
require "action_controller/railtie"
require "action_view/railtie"
require "action_mailer/railtie"
require "active_job/railtie"
require "action_cable/engine"

Bundler.require(*Rails.groups)

module WeatherForecast
  class Application < Rails::Application
    config.load_defaults 7.2

    config.autoload_lib(ignore: %w[assets tasks])
    config.autoload_paths << Rails.root.join("app/errors")

    config.generators do |g|
      g.orm false
      g.test_framework :rspec
    end

    config.x.redis_cache_url = ENV.fetch("REDIS_CACHE_URL", "redis://localhost:6379/0")
  end
end
