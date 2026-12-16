module TitleTransfers
  class Complete
    attr_reader :title_transfer, :archive_vehicle

    def initialize(title_transfer, archive_vehicle: true)
      @title_transfer = title_transfer
      @archive_vehicle = archive_vehicle
    end

    def call
      title_transfer.with_lock do
        return true if title_transfer.completed?

        evaluation = RuleEvaluator.new(title_transfer).call

        unless evaluation.passed?
          title_transfer.update(
            status: 'pending_requirements',
            filing_deadline: evaluation.filing_deadline_date,
            title_fee_cents: evaluation.title_fee_cents,
            compliance_summary: evaluation.to_h.to_json
          )
          failed_labels = evaluation.failed_checks.map(&:label).join(', ')
          title_transfer.errors.add(
            :base,
            "Cannot complete title transfer: #{evaluation.failed_count} required #{evaluation.jurisdiction.name} rule(s) not yet satisfied (#{failed_labels})."
          )
          return false
        end

        title_transfer.update!(
          status: 'completed',
          completed_at: Time.current,
          filing_deadline: evaluation.filing_deadline_date,
          title_fee_cents: evaluation.title_fee_cents,
          compliance_summary: evaluation.to_h.to_json
        )
        title_transfer.vehicle.update!(active: false) if archive_vehicle && title_transfer.vehicle.active?
        true
      end
    end
  end
end
