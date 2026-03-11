require "rails_helper"

RSpec.describe Listing, type: :model do
  describe "validations" do
    it "is valid with a unique listing_number" do
      listing = build(:listing)
      expect(listing).to be_valid
    end

    it "is invalid without listing_number" do
      listing = build(:listing, listing_number: nil)
      expect(listing).not_to be_valid
      expect(listing.errors[:listing_number]).to include("can't be blank")
    end

    it "is invalid with a duplicate listing_number" do
      create(:listing, listing_number: "70001")
      duplicate = build(:listing, listing_number: "70001")
      expect(duplicate).not_to be_valid
    end

    it "is invalid with a negative listing_price" do
      listing = build(:listing, listing_price: -1)
      expect(listing).not_to be_valid
    end
  end

  describe "scopes" do
    let!(:for_sale_listing) { create(:listing, listing_status: "For Sale") }
    let!(:sold_listing)     { create(:listing, :sold) }
    let!(:with_deal)        { create(:listing, :with_hubspot_deal) }

    it ".for_sale returns only For Sale listings" do
      expect(Listing.for_sale).to include(for_sale_listing)
      expect(Listing.for_sale).not_to include(sold_listing)
    end

    it ".sold returns only Sold listings" do
      expect(Listing.sold).to include(sold_listing)
      expect(Listing.sold).not_to include(for_sale_listing)
    end

    it ".without_deal returns listings with no hubspot_deal_id" do
      expect(Listing.without_deal).to include(for_sale_listing)
      expect(Listing.without_deal).not_to include(with_deal)
    end

    it ".with_deal returns listings that have a hubspot_deal_id" do
      expect(Listing.with_deal).to include(with_deal)
    end
  end

  describe "#for_sale?" do
    it "returns true when listing_status is 'For Sale'" do
      expect(build(:listing, listing_status: "For Sale")).to be_for_sale
    end

    it "returns false when listing_status is 'Sold'" do
      expect(build(:listing, :sold)).not_to be_for_sale
    end
  end

  describe "#synced_to_hubspot?" do
    it "returns true when hubspot_deal_id is present" do
      expect(build(:listing, :with_hubspot_deal)).to be_synced_to_hubspot
    end

    it "returns false when hubspot_deal_id is nil" do
      expect(build(:listing)).not_to be_synced_to_hubspot
    end
  end
end
