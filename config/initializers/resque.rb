# frozen_string_literal: true

# Write each Resque log line as JSON in log/resque.log.
# `worker` and `worker_pid` identify the long-lived worker.
# `child_pid` is the child process that ran the job. It changes because Resque runs each job in a child.
resque_log_host = Socket.gethostname
resque_log_worker_pid = Process.pid

resque_log_formatter = proc do |severity, time, _progname, msg|
  message = msg.is_a?(Exception) ? msg.full_message(highlight: false, order: :top) : msg.to_s
  payload = {
    timestamp: time.utc.iso8601(6),
    severity: severity,
    host: resque_log_host,
    worker_pid: resque_log_worker_pid,
    child_pid: Process.pid,
    worker: "#{resque_log_host}:#{resque_log_worker_pid}",
    message: message
  }
  payload[:job_class] = Regexp.last_match(1) if message =~ /"job_class"=>"([^"]+)"/
  payload[:job_id] = Regexp.last_match(1) if message =~ /"job_id"=>"([^"]+)"/

  "#{payload.to_json}\n"
end

Resque.logger = Logger.new(Rails.root.join('log', 'resque.log'))
Resque.logger.level = Logger::INFO
Resque.logger.formatter = resque_log_formatter
