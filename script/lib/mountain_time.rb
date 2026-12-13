# frozen_string_literal: true

require "tzinfo"

# Denver wall-clock times, since the meetup runs on Mountain Time and its UTC
# offset changes with daylight saving.
module MountainTime
  TIMEZONE = TZInfo::Timezone.get("America/Denver")

  # @param date [String] YYYY-MM-DD
  # @param hour [Integer] 24-hour wall-clock hour
  # @return [Time] that wall-clock time with the offset in effect on that date
  def self.on(date, hour: 8)
    year, month, day = date.split("-").map(&:to_i)
    TIMEZONE.local_time(year, month, day, hour, 0, 0)
  end
end
