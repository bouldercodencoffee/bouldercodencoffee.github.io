# frozen_string_literal: true

# Constraints shared by every generated announcement.
module Announcement
  # Mastodon's per-post ceiling. The event page and both social posts use the
  # same string, so it applies to all of them.
  MAX_LENGTH = 500
end
