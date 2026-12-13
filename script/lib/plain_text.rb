# frozen_string_literal: true

# Cleanup for generated announcement text.
module PlainText
  # Typographic punctuation mapped to the ASCII it stands in for.
  TYPOGRAPHIC_PUNCTUATION = {
    "—" => "-", "–" => "-", "‑" => "-", "−" => "-",
    "’" => "'", "‘" => "'",
    "“" => '"', "”" => '"',
    "…" => "...",
    "\u00A0" => " ", "\u2009" => " ", "\u200B" => ""
  }.freeze

  # Replaces those characters only; everything else, emoji included, is left alone.
  #
  # @param text [String]
  # @return [String]
  def self.replace_typographic_punctuation(text)
    text.gsub(Regexp.union(TYPOGRAPHIC_PUNCTUATION.keys), TYPOGRAPHIC_PUNCTUATION)
  end
end
