module WeatherForecastHelper
  SORTED_COUNTRIES_LIST =
    ISO3166::Country.all.sort_by { |country| country.iso_short_name.downcase }.freeze

  def weather_card_style_for(weather_data)
    weather_main = weather_data.weather&.first&.main.to_s
    weather_description = weather_data.weather&.first&.description.to_s.strip
    styles = WeatherCardStyles::LOOKUP
    weather_card_key = styles.key?(weather_main) ? weather_main : "Clouds"
    weather_card_style = styles.fetch(weather_card_key)
    {
      emoji: weather_card_style[:emoji],
      gradient: weather_card_style[:gradient],
      badge: weather_card_style[:badge],
      label: weather_description.presence&.titleize || weather_main.presence || weather_card_key
    }
  end

  def weather_temperature_parts(main, units, field)
    return nil if main.blank?
    return nil if main.send(field).nil?

    case units.to_s
    when "metric"
      [ main.send("#{field}_c").round.to_s, "°C" ]
    when "imperial"
      [ main.send("#{field}_f").round.to_s, "°F" ]
    when "standard"
      [ main.send("#{field}_k").round(1).to_s, " K" ]
    else
      nil
    end
  end

  def sorted_countries
    SORTED_COUNTRIES_LIST
  end

  def flag_emoji_for_country_code(country_code)
    country_code_upcase = country_code.to_s.strip.upcase
    return "" if country_code_upcase.length != 2 || country_code_upcase !~ /\A[A-Z]{2}\z/

    ISO3166::Country[country_code_upcase].emoji_flag
  end

  def country_search_label_for(country_code)
    return "" if country_code.blank?

    country = ISO3166::Country[country_code]
    country ? "#{flag_emoji_for_country_code(country.alpha2)} #{country.iso_short_name} - #{country.alpha2}" : country_code
  end
end
