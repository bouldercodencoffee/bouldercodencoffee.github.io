# frozen_string_literal: true

# Result of a social platform's #post call. `ref` points at the posted message.
PostResult = Data.define(:platform, :error, :ref) do
  def initialize(platform:, error: nil, ref: nil) = super

  def self.success(platform, ref: nil) = new(platform:, ref:)

  def self.failure(platform, error) = new(platform:, error:)

  def success? = error.nil?

  def failure? = !success?
end
