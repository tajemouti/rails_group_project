require 'json'
require 'net/http'
require 'uri'

class RecipePhotoFetcher
  OPEN_TIMEOUT = 3
  READ_TIMEOUT = 5
  USER_AGENT = 'RecipeAtelier/1.0 (https://github.com/tajemouti/rails_group_project)'.freeze

  EXCLUDED_TERMS = %w[
    market restaurant building street crowd logo icon map .svg portrait
    hall shop store interior exterior facade sign menu flag person people
    festival fair stall vendor supermarket grocery
  ].freeze

  CULINARY_KEYWORDS = %w[
    dish plate food meal cooked roast bake grill soup stew salad pasta
    rice curry tagine tart cake bread pizza bowl platter cuisine
  ].freeze

  def initialize(query, exclude_urls: [])
    @query = query.to_s.strip
    @exclude_urls = Array(exclude_urls).map(&:to_s)
  end

  def call
    blocked = existing_recipe_urls + @exclude_urls
    remote = remote_candidates.uniq.reject { |url| blocked.include?(url) }
    candidates = remote.any? ? remote.first(4) : local_fallbacks(blocked).first(4)
    { image_url: candidates.first, alternatives: candidates }
  end

  private

  def existing_recipe_urls
    Recipe.where.not(image_url: [nil, '']).pluck(:image_url)
  rescue StandardError
    []
  end

  def remote_candidates
    return [] if @query.empty?

    urls = fetch_from_pexels
    urls = fetch_from_unsplash if urls.empty?
    urls.concat(fetch_from_mealdb) if urls.size < 4
    urls.concat(fetch_from_wikimedia) if urls.size < 4
    urls.select { |url| clean_dish_url?(url) }
  end

  def fetch_from_pexels
    key = ENV.fetch('PEXELS_API_KEY', '').strip
    return [] if key.empty?

    uri = URI('https://api.pexels.com/v1/search')
    uri.query = URI.encode_www_form(query: "#{@query} food dish plate", orientation: 'landscape', per_page: 6)
    data = get_json(uri, 'Authorization' => key)
    Array(data&.dig('photos')).filter_map { |p| p.dig('src', 'large') }
  end

  def fetch_from_unsplash
    key = ENV.fetch('UNSPLASH_ACCESS_KEY', '').strip
    return [] if key.empty?

    uri = URI('https://api.unsplash.com/search/photos')
    uri.query = URI.encode_www_form(query: "#{@query} cooked dish food", orientation: 'landscape', per_page: 6)
    data = get_json(uri, 'Authorization' => "Client-ID #{key}")
    Array(data&.dig('results')).filter_map { |p| p.dig('urls', 'regular') }
  end

  def fetch_from_mealdb
    terms = [@query.split(/\s+/).first(2).join(' '), @query.split(/\s+/).first, @query.split(/\s+/).last].compact.uniq
    terms.select { |t| t.length >= 3 }.flat_map { |term| mealdb_thumbs_for(term) }.uniq.first(4)
  end

  def mealdb_thumbs_for(term)
    uri = URI('https://www.themealdb.com/api/json/v1/1/search.php')
    uri.query = URI.encode_www_form(s: term)
    data = get_json(uri)
    Array(data&.dig('meals')).filter_map { |meal| meal['strMealThumb'].presence }
  end

  def fetch_from_wikimedia
    uri = URI('https://commons.wikimedia.org/w/api.php')
    uri.query = URI.encode_www_form(
      action: 'query', generator: 'search',
      gsrsearch: "filetype:bitmap #{@query} (dish OR plate OR cooked OR food)",
      gsrnamespace: 6, gsrlimit: 12, prop: 'imageinfo', iiprop: 'url|size|mime',
      iiurlwidth: 1000, format: 'json'
    )
    data = get_json(uri)
    pages = data&.dig('query', 'pages') || {}
    pages.values.filter_map { |page| extract_wikimedia_url(page) }.first(4)
  end

  def extract_wikimedia_url(page)
    title = page['title'].to_s.downcase
    info = Array(page['imageinfo']).first || {}
    return nil if excluded_text?(title) || !valid_wikimedia_image?(info)

    url = info['thumburl'] || info['url']
    return nil unless clean_dish_url?(url) && culinary_match?("#{title} #{url.downcase}")

    url
  end

  def valid_wikimedia_image?(info)
    %w[image/jpeg image/webp].include?(info['mime']) &&
      info['width'].to_i >= 600 &&
      info['height'].to_i >= 400 &&
      info['width'].to_i >= (info['height'].to_i * 0.85)
  end

  def clean_dish_url?(url)
    url.present? && url.start_with?('https://', 'http://') && !excluded_text?(url.downcase)
  end

  def excluded_text?(text)
    EXCLUDED_TERMS.any? { |term| text.include?(term) }
  end

  def culinary_match?(text)
    query_words = @query.downcase.split(/\s+/).select { |w| w.length >= 4 }
    (CULINARY_KEYWORDS + query_words).any? { |kw| text.include?(kw) }
  end

  def get_json(uri, extra_headers = {})
    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = uri.scheme == 'https'
    http.open_timeout = OPEN_TIMEOUT
    http.read_timeout = READ_TIMEOUT

    request = Net::HTTP::Get.new(uri)
    request['User-Agent'] = USER_AGENT
    extra_headers.each { |k, v| request[k] = v }

    response = http.request(request)
    return nil unless response.is_a?(Net::HTTPSuccess)

    JSON.parse(response.body)
  rescue StandardError
    nil
  end

  def local_fallbacks(blocked)
    all_local = ['/images/recipes/default-dish.jpg'] + Recipe::IMAGE_KEYS.map { |k| "/images/recipes/#{k}.jpg" }
    unused = all_local.reject { |path| blocked.include?(path) }
    unused.any? ? unused : ['/images/recipes/default-dish.jpg']
  end
end
