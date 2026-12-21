require 'rails_helper'

RSpec.describe SeedFu do
  it '空のDBに本番データを外部キー制約に従って投入する' do
    allow(described_class).to receive(:quiet).and_return(true)

    described_class.seed([Rails.root.join('db/fixtures/production').to_s])

    expect(PassMark.where(test_id: 11..13).pluck(:test_id)).to contain_exactly(11, 12, 13)
    expect(QuestionTag.where(question_id: 201..800, tag_id: [1, 2, 3]).count).to eq(720)
  end
end
