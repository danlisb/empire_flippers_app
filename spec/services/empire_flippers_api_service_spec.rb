require "rails_helper"

RSpec.describe EmpireFlippersApiService do
  subject(:service) { described_class.new }

  describe "#fetch_for_sale_listings" do
    context "when the API returns listings on a single page" do
      before { stub_ef_for_sale }

      it "returns an array of listing hashes" do
        result = service.fetch_for_sale_listings
        expect(result).to be_an(Array)
        expect(result.size).to eq(1)
      end

      it "returns listings with expected keys" do
        listing = service.fetch_for_sale_listings.first
        expect(listing).to include(
          "listing_number" => "70001",
          "listing_status" => "For Sale",
          "listing_price"  => 150_000.0
        )
      end
    end

    context "when the API returns multiple pages" do
      let(:page1_listings) { Array.new(100) { |i| ef_listing_payload("listing_number" => (70_001 + i).to_s) } }
      let(:page2_listings) { [ef_listing_payload("listing_number" => "70101")] }

      before do
        stub_request(:get, "#{ApiFixtures::EF_BASE_URL}/listings/list")
          .with(query: hash_including("listing_status" => "For Sale", "page" => "1"))
          .to_return(
            status: 200,
            body: { "data" => { "listings" => page1_listings, "pages" => 2, "count" => 101 } }.to_json,
            headers: { "Content-Type" => "application/json" }
          )

        stub_request(:get, "#{ApiFixtures::EF_BASE_URL}/listings/list")
          .with(query: hash_including("listing_status" => "For Sale", "page" => "2"))
          .to_return(
            status: 200,
            body: { "data" => { "listings" => page2_listings, "pages" => 2, "count" => 101 } }.to_json,
            headers: { "Content-Type" => "application/json" }
          )

        allow(service).to receive(:sleep)
      end

      it "fetches all pages and returns combined results" do
        result = service.fetch_for_sale_listings
        expect(result.size).to eq(101)
      end
    end

    context "when the API returns an error" do
      before do
        stub_request(:get, "#{ApiFixtures::EF_BASE_URL}/listings/list")
          .with(query: hash_including("listing_status" => "For Sale"))
          .to_return(status: 500, body: "Internal Server Error")
      end

      it "raises a Faraday error" do
        expect { service.fetch_for_sale_listings }.to raise_error(Faraday::ServerError)
      end
    end

    context "when the API returns malformed JSON" do
      before do
        stub_request(:get, "#{ApiFixtures::EF_BASE_URL}/listings/list")
          .with(query: hash_including("listing_status" => "For Sale"))
          .to_return(status: 200, body: "NOT JSON", headers: { "Content-Type" => "application/json" })
      end

      it "returns an empty array without raising" do
        result = service.fetch_for_sale_listings
        expect(result).to eq([])
      end
    end
  end
end