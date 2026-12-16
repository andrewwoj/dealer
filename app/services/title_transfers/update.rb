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

    attr_reader :title_transfer, :params

    def initialize(title_transfer, params)
      @title_transfer = title_transfer
      @params = params
    end

    def call
      title_transfer.with_lock do
        if title_transfer.completed?
          title_transfer.errors.add(:base, 'Completed title transfers cannot be modified.')
          return false
        end

        title_transfer.assign_attributes(params)
        reset_vehicle_verifications if title_transfer.vehicle_id_changed?
        return false unless title_transfer.valid?

        evaluation = RuleEvaluator.new(title_transfer).call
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
  end
end
