# frozen_string_literal: true

require 'logger'
require 'log4jruby/support/levels'

module Log4jruby
  module Support
    # Everything in Log4jruby::Logger that exists for Rails rather than for parity with the
    # standard ruby Logger. Rails is not a runtime dependency. Nothing here loads it.
    module RailsCompatibility
      # Backtrace frames that ActiveSupport::BroadcastLogger (Rails >= 7.1) puts between the
      # caller and the logger, including JRuby's own (e.g. Array#map)
      BROADCAST_FRAME = %r{active_support/broadcast_logger\.rb:|\Aorg/jruby/}.freeze

      # Compatibility with ActiveSupport::Logger
      # needed to use a Log4jruby::Logger as an ActiveRecord::Base.logger
      def silence(temporary_level = ::Logger::ERROR, &blk)
        with_level(temporary_level, &blk)
      end

      def flush
        # called by Rails
      end

      # Per-thread log level, compatible with ActiveSupport::LoggerThreadSafeLevel.
      #
      # ActiveSupport::BroadcastLogger#silence (Rails >= 7.1) sets +local_level+ on the loggers
      # it wraps rather than calling their +silence+.
      #
      # The local level can only make a logger quieter. Entries that pass it are still
      # subject to the Log4j level, which is shared by all threads. So, unlike with
      # ActiveSupport::Logger, <tt>log_at(:debug)</tt> does not enable debug.
      def local_level
        Thread.current.thread_variable_get(local_level_key)
      end

      # @param level [Integer, Symbol, String, nil] nil removes the local level
      def local_level=(level)
        severity = level.nil? ? nil : Levels.severity(level)
        Thread.current.thread_variable_set(local_level_key, severity)
      end

      private

      def local_level_allows?(severity)
        threshold = local_level
        threshold.nil? || severity >= threshold
      end

      def local_level_key
        @local_level_key ||= :"log4jruby_local_level_#{object_id}"
      end
    end
  end
end
