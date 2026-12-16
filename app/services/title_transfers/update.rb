module TitleTransfers
  class Update
    VEHICLE_VERIFICATION_FIELDS = %i[
      title_document_verified
      bill_of_sale_signed
      odometer_disclosure_signed
      notarization_completed
      lien_release_verified
      vin_inspection_completed
      safety_inspection_completed
      proof_of_insurance_verified
      customs_riv_cleared
    ].freeze

    attr_reader :title_transfer, :params, :uploaded_documents

    def initialize(title_transfer, params, uploaded_documents: {})
      @title_transfer = title_transfer
      @params = params
      @uploaded_documents = uploaded_documents || {}
    end

    def call
      title_transfer.with_lock do
        if title_transfer.completed?
          title_transfer.errors.add(:base, 'Completed title transfers cannot be modified.')
          return false
        end

        title_transfer.assign_attributes(params)
        vehicle_changed = title_transfer.vehicle_id_changed?
        reset_vehicle_verifications if vehicle_changed
        built_docs = attach_uploaded_documents

        valid_transfer = title_transfer.valid?
        valid_docs = validate_documents(built_docs)
        return false unless valid_transfer && valid_docs

        evaluation = RuleEvaluator.new(title_transfer).call
        unless evaluation.documents_complete?
          missing_labels = evaluation.missing_documents.map(&:label).join(', ')
          title_transfer.errors.add(
            :base,
            "Required #{evaluation.jurisdiction.name} documents must be uploaded before proceeding: #{missing_labels}."
          )
          return false
        end

        if vehicle_changed
          title_transfer.documents.where.not(id: nil).where.not(document_type: 'supporting_document').delete_all
        end
        title_transfer.assign_attributes(
          filing_deadline: evaluation.filing_deadline_date,
          title_fee_cents: evaluation.title_fee_cents,
          status: evaluation.passed? ? 'compliant' : 'pending_requirements',
          compliance_summary: evaluation.to_h.to_json
        )
        title_transfer.save
      end
    end

    private

    def reset_vehicle_verifications
      VEHICLE_VERIFICATION_FIELDS.each do |field|
        title_transfer.public_send("#{field}=", false)
      end
    end

    def attach_uploaded_documents
      uploaded_documents.each_with_object([]) do |(doc_type, uploaded_file), docs|
        next if uploaded_file.blank?

        docs << TitleTransferDocument.build_from_upload(
          title_transfer: title_transfer,
          document_type: doc_type.to_s,
          uploaded_file: uploaded_file
        )
      end
    end

    def validate_documents(built_docs)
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
