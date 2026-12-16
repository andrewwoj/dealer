module TitleTransfers
  class Recalculate
    attr_reader :title_transfer

    def initialize(title_transfer)
      @title_transfer = title_transfer
    end

    def call
      return false if title_transfer.completed?

      evaluation = RuleEvaluator.new(title_transfer).call
      title_transfer.update!(
        filing_deadline: evaluation.filing_deadline_date,
        title_fee_cents: evaluation.title_fee_cents,
        status: evaluation.passed? ? 'compliant' : 'pending_requirements',
        compliance_summary: evaluation.to_h.to_json
      )
      evaluation
    end
  end
end
