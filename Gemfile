source "https://rubygems.org"

# The Core 5 candidate still declares 4.3.0. Exercise its real code without
# weakening the gem's runtime dependency while waiting for the release.
if ENV["KITCHEN_PATH"]
  gem "test-kitchen", path: ENV.fetch("KITCHEN_PATH")
else
  gemspec
end

gem "rspec", "~> 3.13"
