# frozen_string_literal: true

require_relative "../ai/ai_service_manager"
require_relative "../../lib/announcement"
require_relative "../../lib/app_logger"
require_relative "../../lib/plain_text"
require_relative "content_template_service"
require_relative "event_prompt_builder"

# Generates the single announcement text used as the event page body and
# Mastodon + Slack posts. Tries the AI client (see AiServiceManager) and
# falls back to ContentTemplateService on error or over-long output.
class EventContentService
  # @param event [EventDetails]
  # @param ai_client [#generate_content] defaults to AiServiceManager.build
  def initialize(event, ai_client: nil)
    @event = event
    @ai_client = ai_client
  end

  # @return [String] the announcement text, never over Announcement::MAX_LENGTH
  def generate
    prompt = EventPromptBuilder.new(event).build
    generate_with_ai(prompt) || ContentTemplateService.new(event).build_content
  end

  private

  attr_reader :event

  def ai_client
    @ai_client ||= AiServiceManager.build
  end

  # @param prompt [String]
  # @return [String, nil] the AI text, or nil when it failed or ran too long
  def generate_with_ai(prompt)
    content = PlainText.replace_typographic_punctuation(ai_client.generate_content(prompt).strip)
    return content if content.length <= Announcement::MAX_LENGTH

    AppLogger.instance.warn \
      "EventContentService: AI output was #{content.length} chars " \
      "(limit #{Announcement::MAX_LENGTH}), falling back to template"
    nil
  rescue => e
    AppLogger.instance.warn \
      "EventContentService: AI generation failed (#{e.class}: #{e.message}), falling back to template"
    nil
  end
end
