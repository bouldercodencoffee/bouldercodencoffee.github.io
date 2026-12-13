# frozen_string_literal: true

require_relative "../test_helper"
require "time"
require_relative "../../plugins/event_helpers"

class EventHelpersTest < Minitest::Test
  EventData = Struct.new(:meeting_date)
  Event = Struct.new(:data)

  class Host
    include EventHelpers
  end

  def event(meeting_date)
    Event.new(EventData.new(Time.parse("#{meeting_date} 08:00:00 -07:00")))
  end

  def now
    Time.parse("2026-12-12 10:00:00 -07:00")
  end

  def test_picks_the_earliest_upcoming_event
    past = event("2026-12-09")
    next_week = event("2026-12-16")
    week_after = event("2026-12-23")

    assert_same next_week, Host.new.featured_event([week_after, past, next_week], now: now)
  end

  def test_falls_back_to_the_latest_event_when_nothing_is_upcoming
    older = event("2026-09-16")
    newer = event("2026-09-23")

    assert_same newer, Host.new.featured_event([older, newer], now: now)
  end

  def test_ignores_a_cancelled_week_that_is_still_upcoming
    cancelled = event("2026-12-16")
    following = event("2026-12-23")

    assert_same cancelled, Host.new.featured_event([following, cancelled], now: now)
  end

  def test_returns_nil_without_events
    assert_nil Host.new.featured_event([], now: now)
  end
end
