module WeatherForecastHelper
  WEATHER_CARD_STYLES = {
    "Thunderstorm" => {
      emoji: "⛈️",
      gradient: "from-purple-700 via-indigo-700 to-slate-800",
      badge: "border border-purple-300 bg-purple-100 text-purple-800 dark:border-purple-600 dark:bg-purple-950/50 dark:text-purple-200",
    },
    "Drizzle" => {
      emoji: "🌦️",
      gradient: "from-sky-400 via-blue-400 to-cyan-300",
      badge: "border border-sky-300 bg-sky-100 text-sky-800 dark:border-sky-600 dark:bg-sky-950/40 dark:text-sky-200",
    },
    "Rain" => {
      emoji: "🌧️",
      gradient: "from-blue-600 via-indigo-500 to-blue-700",
      badge: "border border-indigo-300 bg-indigo-100 text-indigo-800 dark:border-indigo-600 dark:bg-indigo-950/50 dark:text-indigo-200",
    },
    "Snow" => {
      emoji: "❄️",
      gradient: "from-sky-400 via-blue-400 to-indigo-500",
      badge: "border border-blue-200 bg-blue-50 text-blue-700 dark:border-blue-700 dark:bg-blue-950/40 dark:text-blue-200",
    },
    "Mist" => {
      emoji: "🌫️",
      gradient: "from-slate-300 via-gray-300 to-slate-400",
      badge: "border border-slate-300 bg-slate-100 text-slate-700 dark:border-slate-600 dark:bg-slate-800 dark:text-slate-200",
    },
    "Smoke" => {
      emoji: "🏭",
      gradient: "from-gray-500 via-slate-600 to-gray-700",
      badge: "border border-gray-400 bg-gray-200 text-gray-800 dark:border-gray-600 dark:bg-gray-800 dark:text-gray-200",
    },
    "Haze" => {
      emoji: "🌫️",
      gradient: "from-amber-200 via-yellow-200 to-orange-200",
      badge: "border border-amber-300 bg-amber-100 text-amber-900 dark:border-amber-700 dark:bg-amber-950/40 dark:text-amber-200",
    },
    "Dust" => {
      emoji: "💨",
      gradient: "from-amber-600 via-orange-700 to-yellow-800",
      badge: "border border-amber-400 bg-amber-100 text-amber-900 dark:border-amber-700 dark:bg-amber-950/40 dark:text-amber-200",
    },
    "Fog" => {
      emoji: "🌁",
      gradient: "from-gray-300 via-slate-300 to-gray-400",
      badge: "border border-gray-300 bg-gray-100 text-gray-700 dark:border-gray-600 dark:bg-gray-800 dark:text-gray-200",
    },
    "Sand" => {
      emoji: "🏜️",
      gradient: "from-yellow-500 via-amber-500 to-orange-600",
      badge: "border border-amber-400 bg-amber-100 text-amber-900 dark:border-amber-700 dark:bg-amber-950/40 dark:text-amber-200",
    },
    "Ash" => {
      emoji: "🌋",
      gradient: "from-stone-600 via-neutral-700 to-slate-800",
      badge: "border border-stone-400 bg-stone-200 text-stone-800 dark:border-stone-600 dark:bg-stone-800 dark:text-stone-200",
    },
    "Squall" => {
      emoji: "🌬️",
      gradient: "from-teal-500 via-cyan-500 to-emerald-600",
      badge: "border border-teal-300 bg-teal-100 text-teal-800 dark:border-teal-600 dark:bg-teal-950/50 dark:text-teal-200",
    },
    "Tornado" => {
      emoji: "🌪️",
      gradient: "from-rose-900 via-purple-900 to-slate-900",
      badge: "border border-rose-400 bg-rose-100 text-rose-900 dark:border-rose-700 dark:bg-rose-950/50 dark:text-rose-200",
    },
    "Clear" => {
      emoji: "☀️",
      gradient: "from-amber-400 via-orange-400 to-yellow-300",
      badge: "border border-amber-300 bg-amber-100 text-amber-800 dark:border-amber-700 dark:bg-amber-950/40 dark:text-amber-200",
    },
    "Clouds" => {
      emoji: "☁️",
      gradient: "from-slate-400 via-gray-400 to-slate-500",
      badge: "border border-slate-300 bg-slate-100 text-slate-700 dark:border-slate-600 dark:bg-slate-800 dark:text-slate-200",
    },
  }.freeze

  def weather_card_style_for(weather_data)
    weather_main = weather_data.weather&.first&.main.to_s
    weather_description = weather_data.weather&.first&.description.to_s.strip
    weather_card_key = WEATHER_CARD_STYLES.key?(weather_main) ? weather_main : "Clouds"
    weather_card_style = WEATHER_CARD_STYLES.fetch(weather_card_key)
    {
      emoji: weather_card_style[:emoji],
      gradient: weather_card_style[:gradient],
      badge: weather_card_style[:badge],
      label: weather_description.presence&.titleize || weather_main.presence || weather_card_key,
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
