module ApiFixtures
  EF_BASE_URL = "https://api.empireflippers.com/api/v1"

  def ef_listing_payload(overrides = {})
    {
      "listing_number"                => "70001",
      "listing_status"                => "For Sale",
      "listing_price"                 => 150_000.0,
      "listing_multiple"              => 35.0,
      "average_monthly_net_profit"    => 1_500.0,
      "average_monthly_gross_revenue" => 3_000.0,
      "summary"                       => "A profitable online business",
      "niche"                         => "eCommerce",
      "monetizations"                 => ["Display Ads"],
      "url"                           => "https://empireflippers.com/listing/70001",
      "first_listed_at"               => 1.month.ago.iso8601,
      "sold_at"                       => nil
    }.merge(overrides)
  end

  def ef_listing_hash(overrides = {})
    ef_listing_payload(overrides)
  end

  def ef_response_body(listings:, page: 1, pages: 1, count: nil)
    count ||= listings.size
    {
      "data" => {
        "listings" => listings,
        "count"    => count,
        "pages"    => pages
      },
      "errors" => []
    }.to_json
  end

  def stub_ef_for_sale(listings: [ef_listing_payload], pages: 1)
    stub_request(:get, "#{EF_BASE_URL}/listings/list")
      .with(query: hash_including("listing_status" => "For Sale"))
      .to_return(
        status: 200,
        body: ef_response_body(listings: listings, pages: pages),
        headers: { "Content-Type" => "application/json" }
      )
  end
end

RSpec.configure do |config|
  config.include ApiFixtures
  config.before(:each) do
    WebMock.disable_net_connect!
  end
end