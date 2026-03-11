class DailyListingsSyncJob
  include Sidekiq::Job

  sidekiq_options queue: "default", retry: 3

  def perform
    Rails.logger.info("[DailyListingsSyncJob] Starting daily listings sync")

    # Step 1: Pull latest listings from Empire Flippers and persist to DB
    sync_results = SyncListingsService.new.call
    Rails.logger.info("[DailyListingsSyncJob] Listings sync complete: #{sync_results}")

    # Step 2: Create missing HubSpot deals for "For Sale" listings
    hubspot_results = HubspotSyncService.new.call
    Rails.logger.info("[DailyListingsSyncJob] HubSpot sync complete: #{hubspot_results}")
  rescue StandardError => e
    Rails.logger.error("[DailyListingsSyncJob] Job failed: #{e.class} — #{e.message}")
    Rails.logger.error(e.backtrace.first(10).join("\n"))
    raise # Re-raise so Sidekiq retries
  end
end
