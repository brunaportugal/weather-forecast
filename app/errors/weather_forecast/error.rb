module WeatherForecast
  class Error < StandardError; end

  class InvalidInput < Error; end

  class NotFound < Error
    def message
      "We couldn't find the weather for that location.\n\n" \
      "OpenWeather uses this response when the city name, ZIP code, or city ID doesn't match their data, " \
      "or when the request format is wrong: double-check spelling, country, and ZIP format. "
    end
  end

  class RateLimited < Error
    def message = "Too many requests in a short time. Wait a minute and try again."
  end

  class ServerError < Error
    def message = "The weather service is temporarily unavailable."
  end

  class ConnectionError < Error
    def message = "We couldn't reach the weather service. Check your connection and try again."
  end

  class TimeoutError < Error
    def message = "The weather service took too long to respond. Please try again."
  end

  class AuthError < Error
    def message = "Your weather API key was rejected."
  end

  class AccessDenied < Error
    def message = "Access to the weather API was denied."
  end

  class ClientError < Error
    def initialize(detail = nil)
      @detail = detail
    end

    def message
      base = "The weather service couldn't complete this request."
      @detail.present? ? "#{base}\n\n#{@detail}" : base
    end
  end

  class UnknownError < Error
    def initialize(original_message = nil)
      @original_message = original_message
    end

    def message
      if @original_message.present? && !@original_message.include?("include_request: false")
        @original_message
      else
        "Something went wrong while loading the weather. Please try again."
      end
    end
  end
end
