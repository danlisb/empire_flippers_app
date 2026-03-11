require "google/apis/sheets_v4"
require "googleauth"

class GoogleSheetsSyncService
  HEADERS = ["Listing #", "Listing Price", "Summary"].freeze
  CREDENTIALS_PATH = ENV.fetch("GOOGLE_SHEETS_CREDENTIALS_PATH",
                               Rails.root.join("config/google_sheets_credentials.json").to_s)
  SCOPE = Google::Apis::SheetsV4::AUTH_SPREADSHEETS

  def initialize
    @sheets = build_sheets_client
    @spreadsheet_id = ENV.fetch("GOOGLE_SPREADSHEET_ID")
  end

  def call
    clear_and_write(@spreadsheet_id)
    Rails.logger.info("[GoogleSheetsSyncService] Done — spreadsheet_id=#{@spreadsheet_id}")
    @spreadsheet_id
  end

  private

  def build_sheets_client
    service = Google::Apis::SheetsV4::SheetsService.new
    service.authorization = Google::Auth::ServiceAccountCredentials.make_creds(
      json_key_io: File.open(CREDENTIALS_PATH),
      scope: SCOPE
    )
    service
  end

  def clear_and_write(spreadsheet_id)
    @sheets.clear_values(spreadsheet_id, "Folha1")

    listings = Listing.for_sale.order(:listing_number)
    rows = [HEADERS] + listings.map do |l|
      [l.listing_number, l.listing_price&.to_f, l.summary]
    end

    range_end = "C#{rows.size + 1}"
    value_range = Google::Apis::SheetsV4::ValueRange.new(
      range: "Folha1!A1:#{range_end}",
      values: rows
    )

    @sheets.update_spreadsheet_value(
      spreadsheet_id,
      "Folha1!A1:#{range_end}",
      value_range,
      value_input_option: "RAW"
    )
  end
end
