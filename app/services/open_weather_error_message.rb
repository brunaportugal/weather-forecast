class OpenWeatherErrorMessage
  class RateLimited < StandardError
    def response_status
      429
    end
  end

  def self.for(exception)
    new(exception).to_s
  end

  def initialize(exception)
    @exception = exception
  end

  def to_s
    return rate_limit_copy if @exception.is_a?(RateLimited)

    if connection_failure?
      return "We couldn't reach the weather service. Check your connection and try again."
    end

    if timeout?
      return "The weather service took too long to respond. Please try again."
    end

    status = http_status

    case status
    when 404
      not_found_copy
    when 429
      rate_limit_copy
    when 401
      "Your weather API key was rejected."
    when 403
      "Access to the weather API was denied."
    when 500, 502, 503, 504
      server_error_copy
    when 400..499
      client_error_with_optional_detail
    when 500..599
      server_error_copy
    else
      generic_fallback
    end
  end

  private

  def http_status
    return unless @exception.respond_to?(:response_status)

    @exception.response_status
  end

  def connection_failure?
    @exception.is_a?(Faraday::ConnectionFailed) ||
      @exception.is_a?(Faraday::SSLError)
  end

  def timeout?
    @exception.is_a?(Faraday::TimeoutError)
  end

  def not_found_copy
    [
      "We couldn't find the weather for that location.",
      "OpenWeather uses this response when the city name, ZIP code, or city ID doesn't match their data, " \
      "or when the request format is wrong: double-check spelling, country, and ZIP format. "
    ].join("\n\n")
  end

  def server_error_copy
    "The weather service is temporarily unavailable."
  end

  def rate_limit_copy
    "Too many requests in a short time. Wait a minute and try again."
  end

  def client_error_with_optional_detail
    base = "The weather service couldn't complete this request."
    detail = fault_message_if_helpful
    detail.present? ? "#{base}\n\n#{detail}" : base
  end

  def fault_message_if_helpful
    return unless @exception.is_a?(OpenWeather::Errors::Fault)

    msg = @exception.message.to_s.strip
    return if msg.blank?
    return if msg.include?("include_request: false")

    msg
  end

  def generic_fallback
    msg = @exception.message.to_s
    if msg.present? && !msg.include?("include_request: false")
      msg
    else
      "Something went wrong while loading the weather. Please try again."
    end
  end
end
