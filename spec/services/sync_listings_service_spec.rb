require "rails_helper"

RSpec.describe SyncListingsService do
  subject(:service) { described_class.new(api_service: mock_api) }

  let(:mock_api) { instance_double(EmpireFlippersApiService) }

  let(:raw_listing) do
    {
      "listing_number"                => "70001",
      "listing_status"                => "For Sale",
      "listing_price"                 => 150_000.0,
      "listing_multiple"              => 42.5,
      "average_monthly_net_profit"    => 3529.41,
      "average_monthly_gross_revenue" => 5000.0,
      "summary"                       => "A profitable SaaS business",
      "niche"                         => "SaaS",
      "monetizations"                 => ["SaaS"],
      "url"                           => "https://empireflippers.com/listing/70001",
      "first_listed_at"               => "2024-01-01T00:00:00Z",
      "sold_at"                       => nil
    }
  end

  before { allow(mock_api).to receive(:fetch_for_sale_listings).and_return([raw_listing]) }

  describe "#call" do
    context "when no listing exists yet" do
      it "creates a new Listing record" do
        expect { service.call }.to change(Listing, :count).by(1)
      end

      it "returns created: 1" do
        result = service.call
        expect(result).to eq(created: 1, updated: 0, failed: 0)
      end

      it "persists the correct attributes" do
        service.call
        listing = Listing.find_by!(listing_number: "70001")
        expect(listing.listing_price).to eq(150_000.0)
        expect(listing.listing_status).to eq("For Sale")
        expect(listing.summary).to eq("A profitable SaaS business")
      end
    end

    context "when the listing already exists" do
      before { create(:listing, listing_number: "70001", listing_price: 100_000) }

      it "does not create a duplicate" do
        expect { service.call }.not_to change(Listing, :count)
      end

      it "updates the existing listing" do
        service.call
        expect(Listing.find_by!(listing_number: "70001").listing_price).to eq(150_000.0)
      end

      it "returns updated: 1" do
        result = service.call
        expect(result).to eq(created: 0, updated: 1, failed: 0)
      end
    end

    context "when the API returns multiple listings" do
      let(:raw_listing2) { raw_listing.merge("listing_number" => "70002") }

      before { allow(mock_api).to receive(:fetch_for_sale_listings).and_return([raw_listing, raw_listing2]) }

      it "creates all listings" do
        expect { service.call }.to change(Listing, :count).by(2)
      end
    end

    context "when listing data is invalid" do
      let(:invalid_listing) { raw_listing.merge("listing_number" => nil) }

      before { allow(mock_api).to receive(:fetch_for_sale_listings).and_return([invalid_listing]) }

      it "does not crash and increments failed count" do
        result = service.call
        expect(result[:failed]).to eq(1)
      end
    end
  end
end
