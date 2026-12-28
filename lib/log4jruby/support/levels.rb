# frozen_string_literal: true

require 'logger'

module Log4jruby
  module Support
    # Utility methods for dealing with log levels
    class Levels
      LOG4J_LEVELS = {
        Java::org.apache.logging.log4j.Level::DEBUG => ::Logger::DEBUG,
        Java::org.apache.logging.log4j.Level::INFO => ::Logger::INFO,
        Java::org.apache.logging.log4j.Level::WARN => ::Logger::WARN,
        Java::org.apache.logging.log4j.Level::ERROR => ::Logger::ERROR,
        Java::org.apache.logging.log4j.Level::FATAL => ::Logger::FATAL
      }.freeze

      SEVERITIES = {
        debug: ::Logger::DEBUG,
        info: ::Logger::INFO,
        warn: ::Logger::WARN,
        error: ::Logger::ERROR,
        fatal: ::Logger::FATAL,
        unknown: ::Logger::UNKNOWN
      }.freeze

      LOG4J_LEVELS_BY_SEVERITY = LOG4J_LEVELS.invert.freeze
      LEVEL_NAMES = SEVERITIES.invert.reject { |_, name| name == :unknown }.freeze

      class << self
        # ::Logger::Severity value for an Integer or a name (e.g. :warn)
        def severity(level)
          return level if level.is_a?(Integer)

          SEVERITIES.fetch(level.to_s.downcase.to_sym) do
            raise ArgumentError, "Invalid log level: #{level.inspect}"
          end
        end

        # Name of the Log4j level to log a severity at. Log4j has no equivalent of
        # ::Logger::UNKNOWN. It outranks FATAL so it is logged as fatal.
        def level_name(severity)
          LEVEL_NAMES.fetch(severity) { severity < ::Logger::DEBUG ? :trace : :fatal }
        end

        # org.apache.logging.log4j.Level corresponding to level_name(severity)
        def log4j_level_for(severity)
          LOG4J_LEVELS_BY_SEVERITY.fetch(severity) do
            if severity < ::Logger::DEBUG
              Java::org.apache.logging.log4j.Level::TRACE
            else
              Java::org.apache.logging.log4j.Level::FATAL
            end
          end
        end

        def ruby_logger_level(log4j_level)
          LOG4J_LEVELS[log4j_level]
        end

        # rubocop:disable Metrics/AbcSize
        def log4j_level(ruby_logger_level)
          case ruby_logger_level
          when :debug, ::Logger::DEBUG
            Java::org.apache.logging.log4j.Level::DEBUG
          when :info, ::Logger::INFO
            Java::org.apache.logging.log4j.Level::INFO
          when :warn, ::Logger::WARN
            Java::org.apache.logging.log4j.Level::WARN
          when :error, ::Logger::ERROR
            Java::org.apache.logging.log4j.Level::ERROR
          when :fatal, ::Logger::FATAL
            Java::org.apache.logging.log4j.Level::FATAL
          when nil
            # noop
          else
            raise NotImplementedError
          end
        end
        # rubocop:enable Metrics/AbcSize
      end
    end
  end
end
