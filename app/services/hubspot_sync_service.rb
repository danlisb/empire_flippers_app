require "hubspot/codegen/crm/deals/models/simple_public_object_input_for_create"
require "hubspot/codegen/crm/deals/models/public_object_search_request"

class HubspotSyncService
  DEAL_STAGE_DEFAULT = "appointmentscheduled"

  def initialize
    @client = Hubspot::Client.new(access_token: ENV.fetch("HUBSPOT_ACCESS_TOKEN"))
    @deals_api  = @client.crm.deals.basic_api
    @search_api = @client.crm.deals.search_api
  end

  def call
    listings = Listing.for_sale.without_deal
    results  = { created: 0, skipped: 0, failed: 0 }

    listings.each do |listing|
      sync_listing(listing, results)
    end

    Rails.logger.info("[HubspotSyncService] Done — created=#{results[:created]} skipped=#{results[:skipped]} failed=#{results[:failed]}")
    results
  end

  private

  def sync_listing(listing, results)
    existing_deal_id = find_existing_deal(listing.listing_number)

    if existing_deal_id
      listing.update_column(:hubspot_deal_id, existing_deal_id)
      results[:skipped] += 1
      return
    end

    deal = create_deal(listing)
    listing.update_column(:hubspot_deal_id, deal.id)
    results[:created] += 1
  rescue StandardError => e
    results[:failed] += 1
    Rails.logger.error("[HubspotSyncService] Error for listing ##{listing.listing_number}: #{e.message}")
  end

  def find_existing_deal(listing_number)
    filter = Hubspot::Crm::Deals::PublicObjectSearchRequest.new(
      filters_groups: [
        { filters: [{ property_name: "dealname", operator: "EQ", value: deal_name(listing_number) }] }
      ],
      limit: 1,
      properties: ["dealname"]
    )
    results = @search_api.do_search(public_object_search_request: filter)
    results.results.first&.id
  rescue StandardError
    nil
  end

  def create_deal(listing)
    properties = {
      dealname:    deal_name(listing.listing_number),
      amount:      listing.listing_price&.to_s,
      closedate:   close_date_ms,
      description: listing.summary,
      dealstage:   DEAL_STAGE_DEFAULT
    }

    input = Hubspot::Crm::Deals::SimplePublicObjectInputForCreate.new(properties: properties)
    @deals_api.create(simple_public_object_input_for_create: input)
  end

  def deal_name(listing_number)
    "Listing #{listing_number}"
  end

  def close_date_ms
    (30.days.from_now.to_f * 1000).to_i.to_s
  end
end