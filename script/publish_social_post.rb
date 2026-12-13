#!/usr/bin/env ruby
# frozen_string_literal: true

# Posts `social_post` frontmatter to Mastodon + Slack, skipping page/platform
# pairs already in data/social_automation/posted.yml.
#
# Usage:
#   script/publish_social_post.rb                       # every unposted page
#   script/publish_social_post.rb path/to/2026-08-19-the-rayback.md

require "bundler/setup"
require_relative "lib/frontmatter"
require_relative "lib/paths"
require_relative "lib/posted_ledger"
require_relative "services/social_media/social_media_service_manager"

module PublishSocialPost
  # @param argv [Array<String>] ARGV; argv[0] is an optional event file path
  # @param ledger [PostedLedger]
  # @param dir [String] event page directory scanned when no path is given
  # @param now [Time]
  # @raise [RuntimeError] if the named file has no social_post frontmatter field
  # @raise [SystemExit] status 1 if any platform fails
  # @return [void]
  def self.call(argv, ledger: PostedLedger.new, dir: Paths::EVENTS_DIR, now: Time.now)
    path = argv[0]
    path ? publish_file(path, ledger:) : publish_pending(ledger:, dir:, now:)
  end

  # @param path [String]
  # @param ledger [PostedLedger]
  # @return [void]
  def self.publish_file(path, ledger:)
    frontmatter, = Frontmatter.read(path)
    message = frontmatter["social_post"] || raise("#{path} has no social_post frontmatter field")

    exit 1 unless announce(page_name(path), message, ledger:)
  end

  # @param ledger [PostedLedger]
  # @param dir [String]
  # @param now [Time]
  # @return [void]
  def self.publish_pending(ledger:, dir:, now:)
    failed = false

    Dir[File.join(dir, "*.md")].sort.each do |path|
      frontmatter, = Frontmatter.read(path)
      message = frontmatter["social_post"]
      next if message.nil? || past?(frontmatter["meeting_date"], now:)

      failed = true unless announce(page_name(path), message, ledger:)
    end

    exit 1 if failed
  end

  # Posts to the platforms this page has not reached, recording each success.
  #
  # @param page [String] page basename, no extension
  # @param message [String]
  # @param ledger [PostedLedger]
  # @return [Boolean] whether every attempted platform succeeded
  def self.announce(page, message, ledger:)
    platforms = SocialMediaServiceManager::PLATFORMS.reject { |name, _| ledger.posted?(page, name) }
    return true if platforms.empty?

    results = SocialMediaServiceManager.post_to_all(message, platforms: platforms)
    results.each do |result|
      ledger.record(page:, platform: result.platform, ref: result.ref) if result.success?
    end

    failures = results.select(&:failure?)
    failures.each { |result| warn "#{result.platform}: #{result.error}" }
    return false unless failures.empty?

    puts "Posted: #{message}"
    true
  end

  # True when the meetup already happened, so a back catalog never posts.
  #
  # @param meeting_date [Time, nil]
  # @param now [Time]
  # @param grace [Integer]
  # @return [Boolean]
  def self.past?(meeting_date, now:, grace: 24 * 60 * 60)
    return false if meeting_date.nil?

    # Frontmatter gives a date-only value as Date, which can't compare to Time.
    meeting_date = meeting_date.to_time if meeting_date.respond_to?(:to_time)
    meeting_date < now - grace
  end

  # @param path [String]
  # @return [String]
  def self.page_name(path) = File.basename(path, ".md")
end

PublishSocialPost.call(ARGV) if __FILE__ == $PROGRAM_NAME
