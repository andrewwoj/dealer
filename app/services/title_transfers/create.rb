module TitleTransfers
  class Create
    attr_reader :params

    def initialize(params)
      @params = params
    end

    def call
      title_transfer = TitleTransfer.new(params)
      return title_transfer unless title_transfer.valid?

      evaluation = RuleEvaluator.new(title_transfer).call
      title_transfer.assign_attributes(
        filing_deadline: evaluation.filing_deadline_date,
        title_fee_cents: evaluation.title_fee_cents,
        status: evaluation.passed? ? 'compliant' : 'pending_requirements',
        compliance_summary: evaluation.to_h.to_json
      )
      title_transfer.save
      title_transfer
    end
  end
end
