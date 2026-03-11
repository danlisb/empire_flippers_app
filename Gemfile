source "https://rubygems.org"
git_source(:github) { |repo| "https://github.com/#{repo}.git" }

ruby "3.2.2"

gem "rails", "~> 7.1.0"
gem "pg", "~> 1.1"
gem "puma", "~> 6.0"
gem "bootsnap", require: false

# Background jobs
gem "sidekiq", "~> 7.0"
gem "sidekiq-scheduler", "~> 5.0"

# HTTP client
gem "faraday", "~> 2.7"
gem "faraday-retry", "~> 2.2"

# HubSpot API
gem "hubspot-api-client", "~> 19.0"

# Google Sheets API
gem "google-apis-sheets_v4"

group :development, :test do
  gem "rspec-rails", "~> 6.0"
  gem "factory_bot_rails"
  gem "faker"
  gem "dotenv-rails"
end

group :test do
  gem "webmock"
  gem "vcr"
  gem "database_cleaner-active_record"
end
