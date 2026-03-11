require "rails_helper"

RSpec.describe DailyListingsSyncJob, type: :job do
  subject(:job) { described_class.new }

  let(:sync_service)    { instance_double(SyncListingsService,    call: { created: 2, updated: 0, failed: 0 }) }
  let(:hubspot_service) { instance_double(HubspotSyncService,     call: { created: 2, skipped: 0, failed: 0 }) }
  let(:sheets_service)  { instance_double(GoogleSheetsSyncService, call: "fake-sheet-id") }

  before do
    allow(SyncListingsService).to    receive(:new).and_return(sync_service)
    allow(HubspotSyncService).to     receive(:new).and_return(hubspot_service)
    allow(GoogleSheetsSyncService).to receive(:new).and_return(sheets_service)
  end

  describe "#perform" do
    it "calls SyncListingsService" do
      expect(sync_service).to receive(:call)
      job.perform
    end

    it "calls HubspotSyncService" do
      expect(hubspot_service).to receive(:call)
      job.perform
    end

    context "when SyncListingsService raises" do
      before { allow(sync_service).to receive(:call).and_raise(StandardError, "API down") }

      it "re-raises so Sidekiq can retry" do
        expect { job.perform }.to raise_error(StandardError, "API down")
      end
    end
  end
end