module Sidekiq
  module Cron
    class << self
      attr_accessor :configuration
    end

    def self.configure
      self.configuration ||= Configuration.new
      yield(configuration) if block_given?
    end

    def self.reset!
      self.configuration = Configuration.new
    end

    class Configuration
      # Whether Sidekiq-Cron is enabled. When set to false, the schedule file will not be loaded
      # on startup and the poller will not run. Defaults to true.
      attr_accessor :enabled

      # The interval, in seconds, at which to poll for scheduled cron jobs.
      # This determines how frequently the scheduler checks for jobs to enqueue.
      attr_accessor :cron_poll_interval

      # The path to a YAML file containing multiple cron job schedules.
      attr_accessor :cron_schedule_file

      # The maximum number of recent cron job execution histories to retain.
      # This value controls how many past job executions are stored.
      attr_accessor :cron_history_size

      # The number of polling processes for Sidekiq Cron.
      #
      # It is configurable to handle the case where only a subset of Sidekiq process
      # are used for Sidekiq Cron polling where the default would be to poll from all processes.
      #
      # @note The process count is used internally to determine the random poll interval.
      # @see https://github.com/sidekiq/sidekiq/blob/e03b317f2070655c51fad838b0ecfb99c6d6f853/lib/sidekiq/scheduled.rb#L129-L160
      attr_reader :cron_poll_process_count

      # The default namespace is used when no namespace is specified.
      attr_accessor :default_namespace

      # List of available namespaces
      #
      # If not set, Sidekiq Cron will dynamically fetch available namespaces
      # by retrieving existing jobs from Redis.
      #
      # This dynamic fetching can negatively impact performance in certain cases.
      # To mitigate this, you can provide the list of namespaces explicitly.
      # If a job specifies a namespace that is not included in the provided list,
      # a warning will be logged, and the job will be assigned to the default namespace.
      attr_accessor :available_namespaces

      # The namespace to poll for cron jobs. When set, the poller will only fetch and
      # enqueue jobs from this namespace. When nil (default), polls all namespaces.
      attr_accessor :cron_poll_namespace

      # The parsing mode when using the natural language cron syntax from the `fugit` gem.
      #
      # :single -- use the first parsed cron line and ignore the rest (default)
      # :strict -- raise an error if multiple cron lines are parsed from one string
      attr_reader :natural_cron_parsing_mode

      # The poller will not enqueue jobs that are late by more than this amount of seconds.
      # Defaults to 60 seconds.
      #
      # This is useful when Sidekiq (and Sidekiq-Cron) is not used in zero downtime deployments and
      # when the deployment is done and Sidekiq-Cron starts to catch up, it will consider older
      # jobs that missed their schedules during the deployment. E.g., jobs that run once a day.
      attr_accessor :reschedule_grace_period

      def initialize
        @enabled = true
        @cron_poll_interval = 30
        @cron_schedule_file = 'config/schedule.yml'
        @cron_history_size = 10
        @default_namespace = 'default'
        @available_namespaces = [@default_namespace]
        @natural_cron_parsing_mode = :single
        @reschedule_grace_period = 60
        @cron_poll_namespace = nil
      end

      def natural_cron_parsing_mode=(mode)
        unless %i[single strict].include?(mode)
          raise ArgumentError, "Unknown natural cron parsing mode: #{mode.inspect}"
        end

        @natural_cron_parsing_mode = mode
      end

      def cron_poll_process_count=(count)
        unless count.is_a?(Integer) && count.positive?
          raise ArgumentError, "invalid cron process count: #{count.inspect}"
        end

        @cron_poll_process_count = count
      end
    end
  end
end

Sidekiq::Cron.configure
