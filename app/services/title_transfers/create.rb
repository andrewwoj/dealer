module TitleTransfers
  class Create
    attr_reader :params, :uploaded_documents

    def initialize(params, uploaded_documents: {})
      @params = params
      @uploaded_documents = uploaded_documents || {}
    end

    def call
      title_transfer = TitleTransfer.new(params)
      built_docs = attach_uploaded_documents(title_transfer)

      valid_transfer = title_transfer.valid?
      valid_docs = validate_documents(title_transfer, built_docs)
      return title_transfer unless valid_transfer && valid_docs

      evaluation = RuleEvaluator.new(title_transfer).call
      unless evaluation.documents_complete?
        missing_labels = evaluation.missing_documents.map(&:label).join(', ')
        title_transfer.errors.add(
          :base,
          "Required #{evaluation.jurisdiction.name} documents must be uploaded before proceeding: #{missing_labels}."
        )
        return title_transfer
      end

      title_transfer.assign_attributes(
        filing_deadline: evaluation.filing_deadline_date,
        title_fee_cents: evaluation.title_fee_cents,
        status: evaluation.passed? ? 'compliant' : 'pending_requirements',
        compliance_summary: evaluation.to_h.to_json
      )
      title_transfer.save
      title_transfer
    end

    private

    def attach_uploaded_documents(title_transfer)
      uploaded_documents.each_with_object([]) do |(doc_type, uploaded_file), docs|
        next if uploaded_file.blank?

        docs << TitleTransferDocument.build_from_upload(
          title_transfer: title_transfer,
          document_type: doc_type.to_s,
          uploaded_file: uploaded_file
        )
      end
    end

    def validate_documents(title_transfer, built_docs)
      all_valid = true
      built_docs.each do |doc|
        next if doc.valid?

        all_valid = false
        doc.errors.full_messages.each do |msg|
          title_transfer.errors.add(:base, "#{doc.document_type.humanize}: #{msg}")
        end
      end
      all_valid
    end
  end
end
