class CreateListings < ActiveRecord::Migration[7.1]
  def change
    create_table :listings do |t|
      t.string   :listing_number,            null: false
      t.string   :listing_status
      t.decimal  :listing_price,             precision: 15, scale: 2
      t.decimal  :listing_multiple,          precision: 8,  scale: 2
      t.decimal  :average_monthly_net_profit, precision: 15, scale: 2
      t.decimal  :average_monthly_gross_revenue, precision: 15, scale: 2
      t.text     :summary
      t.string   :niche
      t.string   :monetizations,             array: true, default: []
      t.string   :url
      t.string   :hubspot_deal_id
      t.datetime :first_listed_at
      t.datetime :sold_at

      t.timestamps
    end

    add_index :listings, :listing_number, unique: true
    add_index :listings, :listing_status
    add_index :listings, :hubspot_deal_id
  end
end
