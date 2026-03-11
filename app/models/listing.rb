# == Schema Information
#
# Table name: listings
#
#  id                           :bigint           not null, primary key
#  listing_number               :string           not null
#  listing_status               :string
#  listing_price                :decimal(15, 2)
#  listing_multiple             :decimal(8, 2)
#  average_monthly_net_profit   :decimal(15, 2)
#  average_monthly_gross_revenue :decimal(15, 2)
#  summary                      :text
#  niche                        :string
#  monetizations                :string           is an Array
#  url                          :string
#  hubspot_deal_id              :string
#  first_listed_at              :datetime
#  sold_at                      :datetime
#  created_at                   :datetime         not null
#  updated_at                   :datetime         not null

class Listing < ApplicationRecord
  validates :listing_number, presence: true, uniqueness: true
  validates :listing_price, numericality: { greater_than_or_equal_to: 0 }, allow_nil: true

  scope :for_sale,         -> { where(listing_status: "For Sale") }
  scope :sold,             -> { where(listing_status: "Sold") }
  scope :without_deal,     -> { where(hubspot_deal_id: nil) }
  scope :with_deal,        -> { where.not(hubspot_deal_id: nil) }

  def for_sale?
    listing_status == "For Sale"
  end

  def synced_to_hubspot?
    hubspot_deal_id.present?
  end
end
