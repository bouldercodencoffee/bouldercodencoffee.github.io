# frozen_string_literal: true

require "yaml"
require_relative "paths"

# Which pages reached which platform, so a re-run skips them. Keyed by page
# basename.
class PostedLedger
  # @return [Hash] page basename => { platform => reference }
  attr_reader :entries

  # @param path [String]
  def initialize(path = Paths::POSTED_YAML)
    @path = path
    @entries = read
  end

  # Matches on key presence, since `ref` can be nil.
  #
  # @param page [String] page basename, no extension
  # @param platform [Symbol]
  # @return [Boolean]
  def posted?(page, platform)
    (@entries[page] || {}).key?(platform.to_s)
  end

  # Writes through, so a partial run keeps what it delivered.
  #
  # @param page [String]
  # @param platform [Symbol]
  # @param ref [String, Hash, nil] message URL or per-channel ids
  # @return [void]
  def record(page:, platform:, ref:)
    (@entries[page] ||= {})[platform.to_s] = ref
    File.write(@path, "#{sorted(@entries).to_yaml}\n")
  end

  private

  # @return [Hash]
  def read
    return {} unless File.exist?(@path)

    YAML.safe_load_file(@path) || {}
  end

  # Stable key order, so commits only show real changes.
  #
  # @param value [Object]
  # @return [Object]
  def sorted(value)
    return value unless value.is_a?(Hash)

    value.sort.to_h { |key, nested| [key, sorted(nested)] }
  end
end
