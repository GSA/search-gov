# frozen_string_literal: true

require 'resque/failure/multiple'
require 'resque/failure/redis'
require 'resque-scheduler'
require 'resque/scheduler/server'
require 'resque/scheduler/tasks'
require 'resque/server'
require 'resque/job_timeout'
require 'active_scheduler'

# Sinatra 4 HostAuthorization defaults block www.example.com and real hostnames.
# Rails already owns host checks; this mount is behind AffiliateAdminConstraint.
Resque::Server.set :host_authorization, permitted_hosts: []

redis_url = ENV['REDIS_SYSTEM_URL']

Resque.redis = redis_url

Resque::Failure::Multiple.classes = [Resque::Failure::Redis]
Resque::Failure.backend = Resque::Failure::Multiple

Resque::Plugins::JobTimeout.timeout = 1.hour

# Resque reads this when the worker starts, before it forks a child per job.
# Without it the child calls exit!, which skips SemanticLogger's at_exit flush,
# so the last Rails log lines of a job never reach disk.
ENV['RUN_AT_EXIT_HOOKS'] = '1'

# Static schedules live in process memory, so the web UI and scheduler both
# need this. config_for is keyed by Rails.env; fall back to production so
# development/test can still display the crawler schedule.
Rails.application.config.after_initialize do
  yaml_schedule = Rails.application.config_for('resque_schedule')
  if yaml_schedule.blank?
    yaml_schedule = Rails.application.config_for('resque_schedule', env: 'production')
  end
  Resque.schedule = ActiveScheduler::ResqueWrapper.wrap(yaml_schedule || {})
end
