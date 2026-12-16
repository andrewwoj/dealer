require 'rails_helper'

RSpec.describe TitleTransferDocument, type: :model do
  let(:transfer) { create(:title_transfer, jurisdiction_code: 'CA') }

  it 'is valid with valid PDF attributes' do
    doc = build(:title_transfer_document, title_transfer: transfer)
    expect(doc).to be_valid
  end

  it 'rejects unsupported document types' do
    doc = build(:title_transfer_document, title_transfer: transfer, document_type: 'random_type')
    expect(doc).not_to be_valid
    expect(doc.errors[:document_type]).to be_present
  end

  it 'rejects disallowed content types such as HTML or executables' do
    doc = build(:title_transfer_document, title_transfer: transfer, content_type: 'text/html')
    expect(doc).not_to be_valid
    expect(doc.errors[:content_type]).to be_present
  end

  it 'rejects files larger than 10 MB' do
    doc = build(:title_transfer_document, title_transfer: transfer, byte_size: 11.megabytes)
    expect(doc).not_to be_valid
    expect(doc.errors[:byte_size]).to be_present
  end
end
