class DailyListingsSyncJob
  include Sidekiq::Job

  def perform
    sync_result    = SyncListingsService.new.call
    hubspot_result = HubspotSyncService.new.call
    sheets_id      = GoogleSheetsSyncService.new.call

    Rails.logger.info("[DailyListingsSyncJob] sync=#{sync_result.inspect} hubspot=#{hubspot_result.inspect} sheets=#{sheets_id}")
  rescue => e
    Rails.logger.error("[DailyListingsSyncJob] Failed: #{e.class} #{e.message}")
    raise
  end
end
