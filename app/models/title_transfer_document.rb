class TitleTransferDocument < ApplicationRecord
  DOCUMENT_TYPES = %w[
    title_application
    mso_document
    existing_title_document
    bill_of_sale
    odometer_disclosure
    notarized_title
    lien_release
    vin_inspection
    safety_inspection
    proof_of_insurance
    customs_riv
    supporting_document
  ].freeze

  ALLOWED_CONTENT_TYPES = %w[
    application/pdf
    image/jpeg
    image/png
    image/gif
    image/webp
    text/plain
    application/msword
    application/vnd.openxmlformats-officedocument.wordprocessingml.document
  ].freeze

  MAX_BYTE_SIZE = 10.megabytes

  belongs_to :title_transfer

  validates :title_transfer, presence: true
  validates :document_type, presence: true, inclusion: { in: DOCUMENT_TYPES }
  validates :filename, presence: true
  validates :content_type, presence: true,
                           inclusion: { in: ALLOWED_CONTENT_TYPES,
                                        message: 'must be a PDF, image (JPG/PNG/GIF/WEBP), Word document, or plain text file' }
  validates :byte_size, presence: true,
                        numericality: { only_integer: true, greater_than: 0,
                                        less_than_or_equal_to: MAX_BYTE_SIZE,
                                        message: 'must be between 1 byte and 10 MB' }
  validates :file_data, presence: true

  scope :without_file_data, -> { select(column_names - ['file_data']) }
  scope :recent, -> { order(created_at: :desc) }

  def self.build_from_upload(title_transfer:, document_type:, uploaded_file:)
    doc = title_transfer.documents.build(document_type: document_type)
    return doc unless uploaded_file.respond_to?(:read)

    raw_bytes = uploaded_file.read
    raw_bytes = raw_bytes.b if raw_bytes.respond_to?(:b)
    original_name = File.basename(uploaded_file.original_filename.to_s).gsub(/[^\w.\- ()]/, '_')
    original_name = 'document' if original_name.blank? || original_name == '.' || original_name == '..'

    doc.filename = original_name
    doc.content_type = uploaded_file.content_type.to_s.strip
    doc.byte_size = raw_bytes.bytesize
    doc.file_data = raw_bytes
    doc
  end
end

# == Schema Information
#
# Table name: title_transfer_documents
#
#  id                :integer          not null, primary key
#  title_transfer_id :integer          not null
#  document_type     :string           not null
#  filename          :string           not null
#  content_type      :string           not null
#  byte_size         :integer          not null
#  file_data         :binary           not null
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#
# Indexes
#
#  index_title_transfer_docs_on_transfer_and_type       (title_transfer_id,document_type)
#  index_title_transfer_documents_on_title_transfer_id  (title_transfer_id)
#
