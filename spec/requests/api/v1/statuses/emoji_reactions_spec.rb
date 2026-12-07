# frozen_string_literal: true

require 'rails_helper'

# lalafell.org: Fedibird 互換の絵文字リアクション API（+ 本番 4.1 / onsen / glitch-soc の互換経路）
RSpec.describe 'Emoji reactions', :inline_jobs do
  let(:user)    { Fabricate(:user) }
  let(:scopes)  { 'write:favourites' }
  let(:token)   { Fabricate(:accessible_access_token, resource_owner_id: user.id, scopes: scopes) }
  let(:headers) { { 'Authorization' => "Bearer #{token.token}" } }
  let(:status)  { Fabricate(:status) }
  let(:emoji)   { ERB::Util.url_encode('👍') }

  def own_reactions
    user.account.reactions.where(status:).pluck(:name)
  end

  describe 'PUT /api/v1/statuses/:status_id/emoji_reactions/:emoji (Fedibird)' do
    it_behaves_like 'forbidden for wrong scope', 'read read:favourites' do
      subject { put "/api/v1/statuses/#{status.id}/emoji_reactions/#{emoji}", headers: }
    end

    it 'reacts and returns the status with emoji_reactions' do
      put "/api/v1/statuses/#{status.id}/emoji_reactions/#{emoji}", headers: headers

      expect(response).to have_http_status(200)
      expect(own_reactions).to eq ['👍']
      expect(response.parsed_body).to include(
        emoji_reactioned: true,
        emoji_reactions: [a_hash_including(name: '👍', count: 1, me: true, account_ids: [user.account_id.to_s])]
      )
      expect(response.parsed_body[:emoji_reactions].first).to_not have_key(:users)
    end

    it 'returns 422 beyond the per-account limit' do
      Setting.reaction_max_per_account = 1
      Fabricate(:reaction, account: user.account, status:, name: '❤️')

      put "/api/v1/statuses/#{status.id}/emoji_reactions/#{emoji}", headers: headers

      expect(response).to have_http_status(422)
    end
  end

  describe 'POST /api/v1/statuses/:status_id/emoji_reactions (production 4.1)' do
    it 'reacts with the name parameter' do
      post "/api/v1/statuses/#{status.id}/emoji_reactions", params: { name: '👍' }, headers: headers

      expect(response).to have_http_status(200)
      expect(own_reactions).to eq ['👍']
    end
  end

  describe 'POST /api/v1/statuses/:status_id/react/:emoji (glitch-soc)' do
    it 'reacts' do
      post "/api/v1/statuses/#{status.id}/react/#{emoji}", headers: headers

      expect(response).to have_http_status(200)
      expect(own_reactions).to eq ['👍']
    end
  end

  describe 'removing reactions' do
    before do
      Fabricate(:reaction, account: user.account, status:, name: '👍')
      Fabricate(:reaction, account: user.account, status:, name: '❤️')
    end

    it 'DELETE /emoji_reactions/:emoji removes one (Fedibird)' do
      delete "/api/v1/statuses/#{status.id}/emoji_reactions/#{emoji}", headers: headers

      expect(response).to have_http_status(200)
      expect(own_reactions).to eq ['❤️']
    end

    it 'POST /unreact/:emoji removes one (glitch-soc)' do
      post "/api/v1/statuses/#{status.id}/unreact/#{emoji}", headers: headers

      expect(response).to have_http_status(200)
      expect(own_reactions).to eq ['❤️']
    end

    it 'POST /emoji_unreaction removes all (Fedibird)' do
      post "/api/v1/statuses/#{status.id}/emoji_unreaction", headers: headers

      expect(response).to have_http_status(200)
      expect(own_reactions).to be_empty
    end

    it 'POST /emoji_unreactions removes all (onsen)' do
      post "/api/v1/statuses/#{status.id}/emoji_unreactions", headers: headers

      expect(response).to have_http_status(200)
      expect(own_reactions).to be_empty
    end
  end

  describe 'GET /api/v1/statuses/:status_id/emoji_reactioned_by (Fedibird)' do
    let(:scopes) { 'read:favourites' }
    let(:alice) { Fabricate(:account) }
    let(:bob) { Fabricate(:account) }

    before do
      Fabricate(:custom_emoji, shortcode: 'blob')
      Fabricate(:reaction, account: alice, status:, name: '👍')
      Fabricate(:reaction, account: bob, status:, name: 'blob')
    end

    it 'returns each reaction with its account and emoji' do
      get "/api/v1/statuses/#{status.id}/emoji_reactioned_by", headers: headers

      expect(response).to have_http_status(200)
      expect(response.parsed_body).to contain_exactly(
        a_hash_including(name: '👍', account: a_hash_including(id: alice.id.to_s)),
        a_hash_including(name: 'blob', url: a_string_including('http'), domain: nil, account: a_hash_including(id: bob.id.to_s))
      )
    end

    it 'paginates' do
      get "/api/v1/statuses/#{status.id}/emoji_reactioned_by", params: { limit: 1 }, headers: headers

      expect(response.parsed_body.size).to eq 1
      expect(response.headers['Link']).to include('emoji_reactioned_by', 'rel="next"')
    end

    it 'hides suspended accounts' do
      bob.suspend!

      get "/api/v1/statuses/#{status.id}/emoji_reactioned_by", headers: headers

      expect(response.parsed_body.pluck(:name)).to eq ['👍']
    end

    it 'returns 404 for a status the viewer cannot see' do
      private_status = Fabricate(:status, visibility: :private)

      get "/api/v1/statuses/#{private_status.id}/emoji_reactioned_by", headers: headers

      expect(response).to have_http_status(404)
    end
  end
end
