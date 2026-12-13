# frozen_string_literal: true

require_relative "claude_service"
require_relative "chat_completions_service"

# A Factory module to build the AI service selected by the AI_PROVIDER env var.
module AiServiceManager
  PROVIDERS = {
    "openrouter" => {
      base_url: "https://openrouter.ai/api/v1/chat/completions",
      # NOTE: OpenRouter's free model change often
      default_model: "nvidia/nemotron-3-ultra-550b-a55b:free",
      api_key_env: "OPENROUTER_API_KEY"
    },
    "groq" => {
      base_url: "https://api.groq.com/openai/v1/chat/completions",
      default_model: "openai/gpt-oss-120b",
      api_key_env: "GROQ_API_KEY"
    },
    "mistral" => {
      base_url: "https://api.mistral.ai/v1/chat/completions",
      default_model: "mistral-small-latest",
      api_key_env: "MISTRAL_API_KEY"
    }
  }.freeze

  # Builds the AI service configured via the AI_PROVIDER and AI_MODEL env vars.
  # @return [#generate_content] the configured service (defaults to ClaudeService)
  def self.build
    provider = env_or_default("AI_PROVIDER", "claude")
    return ClaudeService.new(model: env_or_default("AI_MODEL", ClaudeService::DEFAULT_MODEL)) if provider == "claude"

    config = PROVIDERS.fetch(provider) do
      raise "Unknown AI_PROVIDER: #{provider.inspect} (expected claude, #{PROVIDERS.keys.join(", ")})"
    end

    ChatCompletionsService.new(
      base_url: config[:base_url],
      model: env_or_default("AI_MODEL", config[:default_model]),
      api_key_env: config[:api_key_env]
    )
  end

  # GitHub Actions sets an env var to "" when the repo variable it references
  # is unset, so ENV.fetch would return "" and skip the caller's default.
  # @param name [String]
  # @param default [String]
  # @return [String]
  def self.env_or_default(name, default)
    value = ENV[name].to_s.strip
    value.empty? ? default : value
  end
  private_class_method :env_or_default
end
