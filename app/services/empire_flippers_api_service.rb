class EmpireFlippersApiService
  BASE_URL = "https://api.empireflippers.com/api/v1"
  DEFAULT_LIMIT = 100
  RATE_LIMIT_DELAY = 1.1 # seconds between requests (API allows 1 req/sec)

  def initialize
    @connection = build_connection
  end

  # Fetches ALL "For Sale" listings, handling pagination automatically.
  # Returns an array of raw listing hashes.
  def fetch_for_sale_listings
    fetch_all_listings(listing_status: "For Sale")
  end

  # Fetches a single listing by listing_number.
  def fetch_all_listings(params = {})
  all_listings = []
  page = 1

  loop do
    response = @connection.get("listings/list", params.merge(page: page, limit: DEFAULT_LIMIT))
    data = parse_response(response)

    break unless data

    listings = data["listings"] || []
    all_listings.concat(listings)

    break if listings.size < DEFAULT_LIMIT || page >= data["pages"].to_i

    page += 1
    sleep(RATE_LIMIT_DELAY)
  end

  all_listings
end

def parse_response(response)
  return nil unless response.success?

  body = JSON.parse(response.body)
  body["data"]
rescue JSON::ParserError => e
  Rails.logger.error("[EmpireFlippersApiService] JSON parse error: #{e.message}")
  nil
end

  def build_connection
    Faraday.new(url: BASE_URL) do |f|
      f.request  :retry, max: 3, interval: 2, backoff_factor: 2,
                         exceptions: [Faraday::TimeoutError, Faraday::ConnectionFailed]
      f.response :raise_error
      f.headers["Accept"]     = "application/json"
      f.headers["User-Agent"] = "EmpireFlippersChallenge/1.0"
      f.options.timeout = 30
    end
  end
end
