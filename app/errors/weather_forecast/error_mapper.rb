module WeatherForecast
  class ErrorMapper
    class << self
      def from(exception)
        return exception if exception.is_a?(Error)
        return RateLimited.new if rate_limited?(exception)
        return NotFound.new if http_status(exception) == 404
        return ConnectionError.new if connection_failure?(exception)
        return TimeoutError.new if timeout?(exception)
        return AuthError.new if http_status(exception) == 401
        return AccessDenied.new if http_status(exception) == 403
        return ServerError.new if (500..599).cover?(http_status(exception).to_i)

        status = http_status(exception)
        return client_error_from(exception) if status && (400..499).cover?(status)

        UnknownError.new(exception.message.to_s)
      end

      private

      def rate_limited?(exception)
        exception.is_a?(Faraday::TooManyRequestsError) || http_status(exception) == 429
      end

      def connection_failure?(exception)
        exception.is_a?(Faraday::ConnectionFailed) || exception.is_a?(Faraday::SSLError)
      end

      def timeout?(exception)
        exception.is_a?(Faraday::TimeoutError)
      end

      def http_status(exception)
        exception.response_status if exception.respond_to?(:response_status)
      end

      def client_error_from(exception)
        ClientError.new(fault_detail(exception))
      end

      def fault_detail(exception)
        return unless exception.is_a?(OpenWeather::Errors::Fault)

        msg = exception.message.to_s.strip
        return if msg.blank? || msg.include?("include_request: false")

        msg
      end
    end
  end
end
