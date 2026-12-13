# frozen_string_literal: true

require_relative "test_helper"
require "tmpdir"
require "fileutils"
require_relative "../script/publish_social_post"

class PublishSocialPostTest < Minitest::Test
  FIXTURE_WITH_POST = File.join(__dir__, "fixtures", "event_with_social_post.md")
  FIXTURE_WITHOUT_POST = File.join(__dir__, "fixtures", "event_without_social_post.md")
  MESSAGE = "Code && Coffee is tomorrow (Wednesday) at The Rayback - 8am start!"
  TOMORROW = Time.now + (24 * 60 * 60)

  def setup
    @tmp = Dir.mktmpdir
    @events = File.join(@tmp, "events")
    FileUtils.mkdir_p(@events)
  end

  def teardown
    FileUtils.remove_entry(@tmp)
  end

  def ledger
    @ledger ||= PostedLedger.new(File.join(@tmp, "posted.yml"))
  end

  def write_page(name, meeting_date: TOMORROW, message: MESSAGE)
    File.write(File.join(@events, "#{name}.md"), <<~PAGE)
      ---
      title: The Rayback
      meeting_date: #{meeting_date}
      social_post: #{message}
      ---

      Body.
    PAGE
  end

  def scan(now: Time.now)
    PublishSocialPost.call([], ledger: ledger, dir: @events, now: now)
  end

  # Stubs post_to_all, exposing the platforms it was asked for.
  def with_platforms(results)
    asked = nil
    stub = lambda do |message, platforms:|
      asked = {message: message, platforms: platforms.keys}
      results
    end

    SocialMediaServiceManager.stub(:post_to_all, stub) { yield -> { asked } }
  end

  def test_raises_when_file_has_no_social_post_field
    error = assert_raises(RuntimeError) do
      PublishSocialPost.call([FIXTURE_WITHOUT_POST], ledger: ledger)
    end
    assert_includes error.message, "has no social_post frontmatter field"
  end

  def test_posts_the_message_and_prints_confirmation
    results = [PostResult.success(:slack), PostResult.success(:mastodon, ref: "https://example/1")]

    with_platforms(results) do |asked|
      out, = capture_io { PublishSocialPost.call([FIXTURE_WITH_POST], ledger: ledger) }

      assert_includes out, "Posted: #{MESSAGE}"
      assert_equal %i[mastodon slack], asked.call[:platforms].sort
    end
  end

  def test_records_each_platform_that_succeeded
    results = [PostResult.success(:slack, ref: {"general" => "123.456"}), PostResult.success(:mastodon, ref: "https://example/1")]

    with_platforms(results) do
      capture_io { PublishSocialPost.call([FIXTURE_WITH_POST], ledger: ledger) }
    end

    reloaded = PostedLedger.new(File.join(@tmp, "posted.yml"))
    assert reloaded.posted?("event_with_social_post", :slack)
    assert reloaded.posted?("event_with_social_post", :mastodon)
    assert_equal({"general" => "123.456"}, reloaded.entries["event_with_social_post"]["slack"])
    assert_equal "https://example/1", reloaded.entries["event_with_social_post"]["mastodon"]
  end

  def test_skips_a_platform_already_recorded
    ledger.record(page: "event_with_social_post", platform: :mastodon, ref: "https://example/1")

    with_platforms([PostResult.success(:slack)]) do |asked|
      capture_io { PublishSocialPost.call([FIXTURE_WITH_POST], ledger: ledger) }

      assert_equal [:slack], asked.call[:platforms]
    end
  end

  def test_does_nothing_when_every_platform_is_recorded
    ledger.record(page: "event_with_social_post", platform: :mastodon, ref: "https://example/1")
    ledger.record(page: "event_with_social_post", platform: :slack, ref: {})

    called = false
    stub = ->(_message, platforms:) { called = true }

    SocialMediaServiceManager.stub(:post_to_all, stub) do
      out, = capture_io { PublishSocialPost.call([FIXTURE_WITH_POST], ledger: ledger) }

      assert_empty out
    end
    refute called
  end

  def test_exits_nonzero_and_warns_when_a_platform_fails
    ledger.record(page: "event_with_social_post", platform: :mastodon, ref: "https://example/1")
    results = [PostResult.success(:slack), PostResult.failure(:mastodon, "401 Unauthorized")]

    with_platforms(results) do
      _, err = capture_io do
        assert_raises(SystemExit) { PublishSocialPost.call([FIXTURE_WITH_POST], ledger: ledger) }
      end

      assert_includes err, "mastodon: 401 Unauthorized"
    end
  end

  def test_records_the_platform_that_worked_when_another_fails
    ledger.record(page: "event_with_social_post", platform: :slack, ref: {})
    results = [PostResult.success(:mastodon, ref: "https://example/1"), PostResult.failure(:slack, "token")]

    with_platforms(results) do
      capture_io { assert_raises(SystemExit) { PublishSocialPost.call([FIXTURE_WITH_POST], ledger: ledger) } }
    end

    assert PostedLedger.new(File.join(@tmp, "posted.yml")).posted?("event_with_social_post", :mastodon)
  end

  def test_posts_every_pending_page
    write_page("2099-06-02-the-rayback")
    write_page("2099-06-09-the-rayback")

    with_platforms([PostResult.success(:mastodon)]) do
      capture_io { scan }

      assert ledger.posted?("2099-06-02-the-rayback", :mastodon)
      assert ledger.posted?("2099-06-09-the-rayback", :mastodon)
    end
  end

  def test_skips_pages_whose_meetup_already_happened
    write_page("2026-08-19-the-rayback", meeting_date: "2026-08-19")

    called = false
    stub = ->(_message, platforms:) { called = true }

    SocialMediaServiceManager.stub(:post_to_all, stub) do
      capture_io { scan(now: Time.now) }
    end

    refute called
    refute ledger.posted?("2026-08-19-the-rayback", :mastodon)
  end

  def test_skips_pages_without_a_social_post
    File.write(File.join(@events, "2099-06-02-the-rayback.md"), <<~PAGE)
      ---
      title: The Rayback
      meeting_date: #{TOMORROW}
      ---

      Body.
    PAGE

    called = false
    stub = ->(_message, platforms:) { called = true }

    SocialMediaServiceManager.stub(:post_to_all, stub) do
      capture_io { scan }
    end

    refute called
  end

  def test_keeps_going_after_one_page_fails
    write_page("2099-06-02-the-rayback", message: "June 2 meetup")
    write_page("2099-06-09-the-rayback", message: "June 9 meetup")

    results = lambda do |message, platforms:|
      message.include?("June 2") ? [PostResult.failure(:mastodon, "boom")] : [PostResult.success(:mastodon)]
    end

    SocialMediaServiceManager.stub(:post_to_all, results) do
      capture_io { assert_raises(SystemExit) { scan } }
    end

    assert ledger.posted?("2099-06-09-the-rayback", :mastodon)
    refute ledger.posted?("2099-06-02-the-rayback", :mastodon)
  end
end
