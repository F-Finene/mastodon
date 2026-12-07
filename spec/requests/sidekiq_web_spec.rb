# frozen_string_literal: true

require 'rails_helper'

# lalafell.org: /sidekiq の Failures（sidekiq-failures）と History（sidekiq-history）タブ
RSpec.describe 'Sidekiq Web UI' do
  let(:job) { { 'class' => 'LinkCrawlWorker', 'args' => [123], 'jid' => 'abc123def456', 'queue' => 'pull', 'enqueued_at' => Time.now.utc.to_f } }

  before { sign_in Fabricate(:owner_user) }

  after { Sidekiq.redis { |conn| conn.del('failed', 'history') } }

  it 'adds the Failures and History tabs' do
    get '/sidekiq'

    expect(response).to have_http_status(200)
    expect(response.body).to include('href="/sidekiq/failures"', 'href="/sidekiq/history"')
  end

  it 'lists failed jobs' do
    failure = job.merge('error_message' => 'boom', 'error_class' => 'RuntimeError', 'failed_at' => Time.now.utc.to_f, 'processor' => 'host:1:abc')
    Sidekiq.redis { |conn| conn.zadd('failed', Time.now.utc.to_f, Sidekiq.dump_json(failure)) }

    get '/sidekiq/failures'

    expect(response).to have_http_status(200)
    expect(response.body).to include('LinkCrawlWorker', 'RuntimeError', 'boom')
  end

  it 'lists started jobs' do
    started = { started_at: Time.now.utc, payload: job, worker: 'LinkCrawlWorker', processor: 'host:1:abc-1', queue: 'pull' }
    Sidekiq.redis { |conn| conn.zadd('history', Time.now.utc.to_f, Sidekiq.dump_json(started)) }

    get '/sidekiq/history'

    expect(response).to have_http_status(200)
    expect(response.body).to include('LinkCrawlWorker')
  end

  # sidekiq-statistic は Sidekiq 8 で起動時に落ちるので入れていない。代わりは本体の Metrics タブ
  it 'shows the built-in metrics page' do
    get '/sidekiq/metrics'

    expect(response).to have_http_status(200)
  end

  it 'is not available to users without the devops permission' do
    sign_in Fabricate(:user)

    get '/sidekiq/failures'

    expect(response).to have_http_status(404)
  end
end
