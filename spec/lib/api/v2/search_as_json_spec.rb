# frozen_string_literal: true

require 'spec_helper'

describe Api::V2::SearchAsJson do
  subject(:serializer) do
    Class.new do
      include Api::V2::SearchAsJson
      public :as_json_build_snippet
    end.new
  end

  describe '#as_json_build_snippet' do
    it 'returns nil when the snippet (description from search results) is nil' do
      expect(serializer.as_json_build_snippet(nil)).to be_nil
    end
  end
end
