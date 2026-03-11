require "rails_helper"

RSpec.describe HubspotSyncService do
  subject(:service) { described_class.new }

  let(:deals_api)  { instance_double(Hubspot::Crm::Deals::BasicApi) }
  let(:search_api) { instance_double(Hubspot::Crm::Deals::SearchApi) }

  let(:fake_deal) do
    instance_double(Hubspot::Crm::Deals::SimplePublicObject, id: "hs-deal-123")
  end

  let(:empty_search_result) do
    instance_double(Hubspot::Crm::Deals::CollectionResponseWithTotalSimplePublicObjectForwardPaging,
                    results: [])
  end

  before do
    allow(Hubspot::Crm::Deals::BasicApi).to receive(:new).and_return(deals_api)
    allow(Hubspot::Crm::Deals::SearchApi).to receive(:new).and_return(search_api)
    allow(search_api).to receive(:do_search).and_return(empty_search_result)
    allow(deals_api).to receive(:create).and_return(fake_deal)

    stub_const("ENV", ENV.to_hash.merge("HUBSPOT_ACCESS_TOKEN" => "test-token"))
  end

  describe "#call" do
    context "when there are For Sale listings without a deal" do
      let!(:listing) { create(:listing, listing_status: "For Sale", hubspot_deal_id: nil) }

      it "creates a HubSpot deal" do
        expect(deals_api).to receive(:create)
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
        existing = instance_double(Hubspot::Crm::Deals::SimplePublicObject, id: "existing-hs-id")
        instance_double(
          Hubspot::Crm::Deals::CollectionResponseWithTotalSimplePublicObjectForwardPaging,
          results: [existing]
        )
      end

      before { allow(search_api).to receive(:do_search).and_return(existing_deal_result) }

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

      before { allow(deals_api).to receive(:create).and_raise(Hubspot::ApiError.new(code: 500)) }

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
