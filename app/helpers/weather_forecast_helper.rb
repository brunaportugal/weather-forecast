module WeatherForecastHelper
  def sorted_iso3166_countries
    ISO3166::Country.all.sort_by { |c| c.iso_short_name.downcase }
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
