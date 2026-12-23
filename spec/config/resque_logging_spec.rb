# frozen_string_literal: true

require 'spec_helper'

describe 'Resque worker-aware logging' do
  subject(:formatter) { Resque.logger.formatter }

  let(:time) { Time.utc(2026, 12, 23, 21, 43, 16) }
  let(:job_message) do
    'got: (Job{searchgov} | ActiveJob::QueueAdapters::ResqueAdapter::JobWrapper | ' \
      '[{"job_class"=>"SearchgovDomainIndexerJob", ' \
      '"job_id"=>"4decea9a-059e-472c-b0fe-5b51aff2b390"}])'
  end

  def parsed_line(message = job_message)
    JSON.parse(formatter.call('INFO', time, nil, message))
  end

  around do |example|
    original_formatter = Resque.logger.formatter
    example.run
    Resque.logger.formatter = original_formatter
  end

  it 'writes one JSON object per line' do
    line = formatter.call('INFO', time, nil, job_message)

    expect(line).to end_with("\n")
    expect { JSON.parse(line) }.not_to raise_error
  end

  it 'includes worker identity fields for CloudWatch filters' do
    payload = parsed_line

    expect(payload).to include(
      'severity' => 'INFO',
      'host' => Socket.gethostname,
      'worker_pid' => Process.pid,
      'child_pid' => Process.pid,
      'worker' => "#{Socket.gethostname}:#{Process.pid}",
      'message' => job_message
    )
    expect(payload['timestamp']).to eq(time.iso8601(6))
  end

  it 'extracts job_class and job_id from Resque lifecycle messages' do
    payload = parsed_line

    expect(payload['job_class']).to eq('SearchgovDomainIndexerJob')
    expect(payload['job_id']).to eq('4decea9a-059e-472c-b0fe-5b51aff2b390')
  end

  it 'keeps the worker pid after a job child process logs' do
    original_worker_pid = parsed_line['worker_pid']
    allow(Process).to receive(:pid).and_return(original_worker_pid + 1)

    payload = parsed_line('done: job finished')

    expect(payload['worker_pid']).to eq(original_worker_pid)
    expect(payload['child_pid']).to eq(original_worker_pid + 1)
    expect(payload['worker']).to eq("#{Socket.gethostname}:#{original_worker_pid}")
  end

  it 'keeps the worker-aware formatter after a worker starts' do
    expect(ENV.fetch('VERBOSE', nil)).to be_blank
    expect(ENV.fetch('VVERBOSE', nil)).to be_blank

    Resque::Worker.new('*')

    payload = parsed_line
    expect(payload['worker']).to eq("#{Socket.gethostname}:#{Process.pid}")
    expect(payload['message']).to eq(job_message)
  end
end
