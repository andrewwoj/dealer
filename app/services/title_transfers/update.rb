module TitleTransfers
  class Update
    attr_reader :title_transfer, :params

    def initialize(title_transfer, params)
      @title_transfer = title_transfer
      @params = params
    end

    def call
      if title_transfer.completed?
        title_transfer.errors.add(:base, 'Completed title transfers cannot be modified.')
        return false
      end

      title_transfer.assign_attributes(params)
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
end
