require "rails_helper"

RSpec.describe HubspotSyncService do
  subject(:service) { described_class.new }

  let(:deals_api)  { double("deals_api") }
  let(:search_api) { double("search_api") }

  let(:fake_deal) do
    double("fake_deal", id: "hs-deal-123")
  end

  let(:empty_search_result) do
    double("empty_search_result", results: [])
  end

  before do
    fake_client = double("hubspot_client")
    fake_crm    = double("crm")
    fake_deals  = double("deals")

    allow(Hubspot::Client).to receive(:new).and_return(fake_client)
    allow(fake_client).to receive(:crm).and_return(fake_crm)
    allow(fake_crm).to receive(:deals).and_return(fake_deals)
    allow(fake_deals).to receive(:basic_api).and_return(deals_api)
    allow(fake_deals).to receive(:search_api).and_return(search_api)

    allow(search_api).to receive(:do_search).and_return(empty_search_result)
    allow(deals_api).to receive(:create).and_return(fake_deal)

    stub_const("ENV", ENV.to_hash.merge("HUBSPOT_ACCESS_TOKEN" => "test-token"))
  end

  describe "#call" do
    context "when there are For Sale listings without a deal" do
      let!(:listing) { create(:listing, listing_status: "For Sale", hubspot_deal_id: nil) }

      it "creates a HubSpot deal" do
        expect(deals_api).to receive(:create).and_return(fake_deal)
        service.call
      end

      it "stores the deal ID on the listing" do
        service.call
        expect(listing.reload.hubspot_deal_id).to eq("hs-deal-123")
      end

      it "returns created: 1" do
        result = service.call
        expect(result).to eq(created: 1, skipped: 0, failed: 0)
      end

      it "passes correct deal properties to HubSpot" do
        expected_name = "Listing #{listing.listing_number}"
        expect(deals_api).to receive(:create) do |args|
          props = args[:simple_public_object_input_for_create].properties
          expect(props[:dealname]).to eq(expected_name)
          expect(props[:amount]).to eq(listing.listing_price.to_s)
          expect(props[:description]).to eq(listing.summary)
          fake_deal
        end
        service.call
      end
    end

    context "when the listing already has a HubSpot deal ID" do
      let!(:listing) { create(:listing, :with_hubspot_deal) }

      it "does not create a new deal" do
        expect(deals_api).not_to receive(:create)
        service.call
      end
    end

    context "when HubSpot already has a deal with the same name (duplicate prevention)" do
      let!(:listing) { create(:listing, listing_status: "For Sale", hubspot_deal_id: nil) }

      let(:existing_deal_result) do
        existing = double("existing_deal", id: "existing-hs-id")
        double("search_result", results: [existing])
      end

      before do
        allow(search_api).to receive(:do_search) do
          puts "DO_SEARCH CALLED, returning existing_deal_result with #{existing_deal_result.results.size} results"
          existing_deal_result
        end
      end

      it "does not create another deal in HubSpot" do
        expect(deals_api).not_to receive(:create)
        service.call
      end

      it "stores the existing deal ID locally" do
        service.call
        expect(listing.reload.hubspot_deal_id).to eq("existing-hs-id")
      end

      it "returns skipped: 1" do
        result = service.call
        expect(result).to eq(created: 0, skipped: 1, failed: 0)
      end
    end

    context "when HubSpot API raises an error" do
      let!(:listing) { create(:listing, listing_status: "For Sale", hubspot_deal_id: nil) }

      before { allow(deals_api).to receive(:create).and_raise(StandardError.new("HubSpot error")) }

      it "increments failed and does not raise" do
        result = service.call
        expect(result[:failed]).to eq(1)
      end

      it "does not update the listing's hubspot_deal_id" do
        service.call
        expect(listing.reload.hubspot_deal_id).to be_nil
      end
    end
  end
end