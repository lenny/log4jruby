# frozen_string_literal: true

require 'logger'
require 'log4jruby/support/levels'

module Log4jruby
  module Support
    # Per-thread log level, compatible with ActiveSupport::LoggerThreadSafeLevel.
    #
    # ActiveSupport::BroadcastLogger#silence (Rails >= 7.1) sets +local_level+ on the loggers
    # it wraps rather than calling their +silence+.
    #
    # The local level can only make a logger quieter. Entries that pass it are still
    # subject to the Log4j level, which is shared by all threads. So, unlike with
    # ActiveSupport::Logger, <tt>log_at(:debug)</tt> does not enable debug.
    module LocalLevel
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
