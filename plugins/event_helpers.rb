# frozen_string_literal: true

module EventHelpers
  # The next meetup, or the most recent one when the upcoming page has not been
  # generated yet (that happens the Tuesday before).
  #
  # @param events [Array<#data>] event resources, any order
  # @param now [Time] the point to measure against
  # @return [#data, nil]
  def featured_event(events, now:)
    events.select { |event| event.data.meeting_date >= now }
      .min_by { |event| event.data.meeting_date } ||
      events.max_by { |event| event.data.meeting_date }
  end
end

Bridgetown::TemplateView::Helpers.include(EventHelpers) if defined?(Bridgetown::TemplateView::Helpers)
