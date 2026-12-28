# frozen_string_literal: true

require 'spec_helper'

require 'log4jruby'
require 'active_support'
begin
  require 'active_support/broadcast_logger'
rescue LoadError
  # ActiveSupport < 7.1, the newest available to JRuby < 9.4
end

module Log4jruby
  describe Support::RailsCompatibility do
    before do
      Support::LogManager.reset
    end

    subject { Logger.get('Test', level: :debug) }

    let(:log4j) { subject.log4j_logger }

    it 'should respond to :flush' do
      expect(subject.respond_to?(:flush)).to eq(true)
    end

    describe '#local_level' do
      after { subject.local_level = nil }

      it 'drops entries below it and keeps the rest' do
        subject.local_level = ::Logger::ERROR
        expect(log4j).not_to receive(:warn)
        expect(log4j).to receive(:error).with('-- : kept', nil)
        subject.warn('dropped')
        subject.add(::Logger::WARN, 'dropped')
        subject.error('kept')
      end

      it 'applies to log_error and log_fatal' do
        subject.local_level = ::Logger::FATAL
        expect(log4j).not_to receive(:error)
        expect(log4j).to receive(:fatal)
        subject.log_error('dropped', StandardError.new)
        subject.log_fatal('kept', StandardError.new)
      end

      it 'keeps unknown entries when it is ::Logger::UNKNOWN' do
        subject.local_level = ::Logger::UNKNOWN
        expect(log4j).to receive(:fatal).with('-- : kept', nil).twice
        subject.fatal('dropped')
        subject.unknown('kept')
        subject.add(::Logger::UNKNOWN, 'kept')
      end

      it 'is reflected by <level>?' do
        subject.local_level = ::Logger::ERROR
        expect(subject.warn?).to eq(false)
        expect(subject.error?).to eq(true)
      end

      it 'does not enable entries below the log4j level' do
        subject.level = :error
        subject.local_level = ::Logger::DEBUG
        expect(subject.debug?).to eq(false)
      end

      it 'does not change the shared level' do
        subject.local_level = ::Logger::ERROR
        expect(subject.level).to eq(::Logger::DEBUG)
      end

      it 'applies only to the thread that set it' do
        subject.local_level = ::Logger::ERROR
        expect(Thread.new { subject.debug? }.value).to eq(true)
      end

      it 'applies only to the logger it is set on' do
        subject.local_level = ::Logger::ERROR
        expect(Logger.get('Other', level: :debug).debug?).to eq(true)
      end

      it 'accepts level names and nil' do
        subject.local_level = :warn
        expect(subject.local_level).to eq(::Logger::WARN)
        subject.local_level = nil
        expect(subject.local_level).to be_nil
      end

      it 'rejects an invalid level' do
        expect { subject.local_level = :nonsense }.to raise_error(ArgumentError)
        expect { subject.local_level = 1.5 }.to raise_error(ArgumentError)
      end
    end

    describe '#silence', 'temporarily changes the log level' do
      it 'should change the log level inside the block' do
        subject.silence(::Logger::WARN) do
          expect(subject.level).to eq(::Logger::WARN)
        end
      end

      it 'should restore the log level after the block' do
        expect(subject.level).to eq(::Logger::DEBUG)
        subject.silence(::Logger::WARN) do
          expect(subject.level).to eq(::Logger::WARN)
        end
        expect(subject.level).to eq(::Logger::DEBUG)
      end

      it 'defaults to error level' do
        subject.silence do
          expect(subject.level).to eq(::Logger::ERROR)
        end
      end
    end

    if defined?(ActiveSupport::BroadcastLogger)
      describe 'through ActiveSupport::BroadcastLogger' do
        let(:broadcast) { ActiveSupport::BroadcastLogger.new(subject) }

        it 'supports the methods it forwards' do
          forwarded = ActiveSupport::BroadcastLogger.public_instance_methods(false)
                                                    .grep(/\A(<<|[a-z_]+[!?=]?)\z/)
          own = %i[broadcasts broadcast_to stop_broadcasting_to progname progname=
                   silencer silencer=]
          missing = (forwarded - own).reject { |name| subject.respond_to?(name) }
          expect(missing).to eq([])
        end

        it 'logs with #add' do
          expect(log4j).to receive(:fatal).with('-- : message', nil)
          broadcast.add(::Logger::FATAL, 'message')
        end

        it 'drops entries below the level inside #silence only' do
          expect(log4j).to receive(:error).with('-- : kept', nil)
          expect(log4j).to receive(:info).with('-- : after', nil)
          broadcast.silence do
            broadcast.info('dropped')
            broadcast.error('kept')
          end
          broadcast.info('after')
        end

        it 'reports the original caller with tracing on' do
          subject.tracing = true
          locations = []
          allow(log4j).to receive(:error) do
            context = Java::org.apache.logging.log4j.ThreadContext
            locations << [context.get('fileName'), context.get('lineNumber').to_i]
          end

          first_line = __LINE__ + 1
          broadcast.error('test')
          broadcast.add(::Logger::ERROR, 'test')
          broadcast.log_error('test', StandardError.new)

          expect(locations).to eq([[__FILE__, first_line], [__FILE__, first_line + 1],
                                   [__FILE__, first_line + 2]])
        end
      end
    end
  end
end
