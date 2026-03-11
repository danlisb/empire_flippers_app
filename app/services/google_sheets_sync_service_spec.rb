require "rails_helper"

RSpec.describe GoogleSheetsSyncService do
  subject(:service) { described_class.new }

  let(:sheets_api)   { instance_double(Google::Apis::SheetsV4::SheetsService) }
  let(:spreadsheet_id) { "fake-spreadsheet-id" }

  let(:fake_spreadsheet) do
    double("spreadsheet", spreadsheet_id: spreadsheet_id)
  end

  before do
    allow(Google::Apis::SheetsV4::SheetsService).to receive(:new).and_return(sheets_api)
    allow(sheets_api).to receive(:authorization=)
    allow(Google::Auth::ServiceAccountCredentials).to receive(:make_creds).and_return(double("creds"))
    allow(SpreadsheetStore).to receive(:id).and_return(nil)
    allow(SpreadsheetStore).to receive(:save)
    allow(sheets_api).to receive(:create_spreadsheet).and_return(fake_spreadsheet)
    allow(sheets_api).to receive(:clear_values)
    allow(sheets_api).to receive(:update_spreadsheet_value)
  end

  describe "#call" do
    context "when no spreadsheet exists yet" do
      it "creates a new spreadsheet" do
        expect(sheets_api).to receive(:create_spreadsheet)
        service.call
      end

      it "saves the spreadsheet ID" do
        expect(SpreadsheetStore).to receive(:save).with(spreadsheet_id)
        service.call
      end

      it "returns the spreadsheet ID" do
        expect(service.call).to eq(spreadsheet_id)
      end
    end

    context "when a spreadsheet already exists" do
      before do
        allow(SpreadsheetStore).to receive(:id).and_return(spreadsheet_id)
        allow(sheets_api).to receive(:get_spreadsheet).and_return(fake_spreadsheet)
      end

      it "reuses the existing spreadsheet" do
        expect(sheets_api).not_to receive(:create_spreadsheet)
        service.call
      end
    end

    context "when writing data" do
      let!(:listing) { create(:listing, listing_status: "For Sale") }

      it "clears the sheet before writing" do
        expect(sheets_api).to receive(:clear_values).with(spreadsheet_id, "Sheet1")
        service.call
      end

      it "writes header row and listing data" do
        expect(sheets_api).to receive(:update_spreadsheet_value) do |id, _range, value_range, _opts|
          values = value_range.values
          expect(values.first).to eq(["Listing #", "Listing Price", "Summary"])
          expect(values.size).to eq(2) # header + 1 listing
          fake_spreadsheet
        end
        service.call
      end
    end
  end
end
