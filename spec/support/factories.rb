FactoryBot.define do
  factory :listing do
    sequence(:listing_number) { |n| "7000#{n}" }
    listing_status            { "For Sale" }
    listing_price             { 50_000 }
    listing_multiple          { 35.0 }
    average_monthly_net_profit   { 1_500 }
    average_monthly_gross_revenue { 3_000 }
    summary                   { "A profitable online business" }
    niche                     { "eCommerce" }
    monetizations             { ["Display Ads"] }
    url                       { "https://empireflippers.com/listing/70001" }
    hubspot_deal_id           { nil }
    first_listed_at           { 1.month.ago }
    sold_at                   { nil }

    trait :sold do
      listing_status { "Sold" }
      sold_at        { 1.week.ago }
    end

    trait :with_hubspot_deal do
      hubspot_deal_id { "hs_deal_#{SecureRandom.hex(4)}" }
    end
  end
end