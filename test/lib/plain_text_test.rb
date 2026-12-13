# frozen_string_literal: true

require_relative "../test_helper"
require_relative "../../script/lib/plain_text"

class PlainTextTest < Minitest::Test
  def test_replaces_typographic_quotes_dashes_and_ellipsis
    text = "coffee—code ’n’ stuff … 8–9"

    assert_equal "coffee-code 'n' stuff ... 8-9", PlainText.replace_typographic_punctuation(text)
  end

  def test_replaces_non_breaking_and_zero_width_spaces
    text = "a\u00A0b\u2009c\u200Bd"

    assert_equal "a b cd", PlainText.replace_typographic_punctuation(text)
  end

  def test_leaves_emoji_sequences_intact
    text = "🧑‍💻👩‍💻👨‍💻 🇺🇸 1️⃣ 👋🏽"

    assert_equal text, PlainText.replace_typographic_punctuation(text)
  end

  def test_leaves_other_non_ascii_text_intact
    text = "café, jalapeño, 咖啡, مرحبا, 72°, ™"

    assert_equal text, PlainText.replace_typographic_punctuation(text)
  end

  def test_leaves_ascii_unchanged
    text = "Plain ASCII - already fine."

    assert_equal text, PlainText.replace_typographic_punctuation(text)
  end
end
