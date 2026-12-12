require 'json'
require 'net/http'
require 'uri'

class RecipePhotoFetcher
  OPEN_TIMEOUT = 3
  READ_TIMEOUT = 5
  USER_AGENT = 'RecipeAtelier/1.0 (https://github.com/tajemouti/rails_group_project)'.freeze

  LOCAL_KEYWORD_MAP = {
    'tagine' => '/images/recipes/tagine.jpg',
    'chicken' => '/images/recipes/tagine.jpg',
    'lamb' => '/images/recipes/tagine.jpg',
    'bread' => '/images/recipes/focaccia.jpg',
    'focaccia' => '/images/recipes/focaccia.jpg',
    'fish' => '/images/recipes/seabass.jpg',
    'salmon' => '/images/recipes/seabass.jpg',
    'seabass' => '/images/recipes/seabass.jpg',
    'risotto' => '/images/recipes/risotto.jpg',
    'mushroom' => '/images/recipes/risotto.jpg',
    'rice' => '/images/recipes/risotto.jpg',
    'egg' => '/images/recipes/shakshuka.jpg',
    'shakshuka' => '/images/recipes/shakshuka.jpg',
    'pasta' => '/images/recipes/pesto.jpg',
    'pesto' => '/images/recipes/pesto.jpg',
    'chocolate' => '/images/recipes/tart.jpg',
    'tart' => '/images/recipes/tart.jpg',
    'cake' => '/images/recipes/tart.jpg',
    'ratatouille' => '/images/recipes/ratatouille.jpg',
    'vegetable' => '/images/recipes/ratatouille.jpg',
    'aubergine' => '/images/recipes/aubergine.jpg',
    'eggplant' => '/images/recipes/aubergine.jpg'
  }.freeze

  def initialize(query)
    @query = query.to_s.strip
  end

  def call
    urls = remote_candidates.uniq
    urls.concat(local_fallbacks)
    unique_urls = urls.uniq.first(4)
    { image_url: unique_urls.first, alternatives: unique_urls }
  end

  private

  def remote_candidates
    return [] if @query.empty?

    urls = fetch_from_pexels
    urls = fetch_from_unsplash if urls.empty?
    urls.concat(fetch_from_mealdb) if urls.size < 3
    urls.concat(fetch_from_wikimedia) if urls.size < 3
    urls
  end

  def fetch_from_pexels
    key = ENV.fetch('PEXELS_API_KEY', '').strip
    return [] if key.empty?

    uri = URI('https://api.pexels.com/v1/search')
    uri.query = URI.encode_www_form(query: @query, orientation: 'landscape', per_page: 4)
    data = get_json(uri, 'Authorization' => key)
    Array(data&.dig('photos')).filter_map { |p| p.dig('src', 'large') }
  end

  def fetch_from_unsplash
    key = ENV.fetch('UNSPLASH_ACCESS_KEY', '').strip
    return [] if key.empty?

    uri = URI('https://api.unsplash.com/search/photos')
    uri.query = URI.encode_www_form(query: @query, orientation: 'landscape', per_page: 4)
    data = get_json(uri, 'Authorization' => "Client-ID #{key}")
    Array(data&.dig('results')).filter_map { |p| p.dig('urls', 'regular') }
  end

  def fetch_from_mealdb
    keyword = @query.split(/\s+/).first(2).join(' ')
    uri = URI('https://www.themealdb.com/api/json/v1/1/search.php')
    uri.query = URI.encode_www_form(s: keyword)
    data = get_json(uri)
    Array(data&.dig('meals')).first(3).filter_map { |m| m['strMealThumb'] }
  end

  def fetch_from_wikimedia
    uri = URI('https://commons.wikimedia.org/w/api.php')
    uri.query = URI.encode_www_form(
      action: 'query', generator: 'search', gsrsearch: "filetype:bitmap #{@query}",
      gsrnamespace: 6, gsrlimit: 6, prop: 'imageinfo', iiprop: 'url|size|mime',
      iiurlwidth: 1000, format: 'json'
    )
    data = get_json(uri)
    pages = data&.dig('query', 'pages') || {}
    pages.values.filter_map { |page| extract_wikimedia_url(page) }.first(3)
  end

  def extract_wikimedia_url(page)
    info = Array(page['imageinfo']).first || {}
    return nil unless info['mime'] == 'image/jpeg'
    return nil if info['width'].to_i < 600 || info['height'].to_i < 400

    info['thumburl'] || info['url']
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

  def local_fallbacks
    downcased = @query.downcase
    matched = LOCAL_KEYWORD_MAP.each_with_object([]) do |(kw, path), acc|
      acc << path if downcased.include?(kw)
    end
    (matched + ['/images/recipes/default-dish.jpg', '/images/recipes/tagine.jpg', '/images/recipes/risotto.jpg']).uniq
  end
end
