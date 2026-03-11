class SyncListingsService
  def initialize(api_service: EmpireFlippersApiService.new)
    @api_service = api_service
  end

  # Fetches all "For Sale" listings from the EF API and upserts them in the DB.
  # Returns a hash with counts: { created:, updated:, failed: }
  def call
    raw_listings = @api_service.fetch_for_sale_listings
    results = { created: 0, updated: 0, failed: 0 }

    raw_listings.each do |raw|
      upsert_listing(raw, results)
    end

    Rails.logger.info(
      "[SyncListingsService] Done — " \
      "created=#{results[:created]} updated=#{results[:updated]} failed=#{results[:failed]}"
    )

    results
  end

  private

  def upsert_listing(raw, results)
    attrs = map_attributes(raw)
    listing = Listing.find_or_initialize_by(listing_number: attrs[:listing_number])
    new_record = listing.new_record?

    if listing.update(attrs)
      new_record ? results[:created] += 1 : results[:updated] += 1
    else
      results[:failed] += 1
      Rails.logger.warn(
        "[SyncListingsService] Failed to upsert listing ##{attrs[:listing_number]}: " \
        "#{listing.errors.full_messages.join(', ')}"
      )
    end
  rescue StandardError => e
    results[:failed] += 1
    Rails.logger.error("[SyncListingsService] Error processing listing: #{e.message}")
  end

  # Maps raw API hash keys to our DB column names.
  def map_attributes(raw)
    {
      listing_number:                raw["listing_number"]&.to_s,
      listing_status:                raw["listing_status"],
      listing_price:                 raw["listing_price"],
      listing_multiple:              raw["listing_multiple"],
      average_monthly_net_profit:    raw["average_monthly_net_profit"],
      average_monthly_gross_revenue: raw["average_monthly_gross_revenue"],
      summary:                       raw["summary"],
      niche:                         raw["niche"],
      monetizations:                 Array(raw["monetizations"]),
      url:                           raw["url"],
      first_listed_at:               raw["first_listed_at"],
      sold_at:                       raw["sold_at"]
    }
  end
end
