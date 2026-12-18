source "https://rubygems.org"

gem "jekyll", "~> 4.4"

group :jekyll_plugins do
  gem "jekyll-feed", "~> 0.18"
  gem "jekyll-seo-tag", "~> 2.9"
  gem "jekyll-sitemap", "~> 1.4"
end

group :test do
  gem "html-proofer", "~> 5.2"
end

# `jekyll serve` needs a web server on Ruby 3+.
gem "webrick", "~> 1.9"

# Liquid 4 requires bigdecimal, which stopped being a default gem in Ruby 3.4.
gem "bigdecimal", "~> 3.1"
