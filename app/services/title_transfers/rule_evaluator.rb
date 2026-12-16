module TitleTransfers
  class RuleEvaluator
    Check = Struct.new(:key, :label, :required, :status, :message) do
      def passed?
        status == 'passed'
      end

      def failed?
        status == 'failed'
      end

      def not_applicable?
        status == 'not_applicable'
      end

      def to_h
        {
          key: key.to_s,
          label: label,
          required: required,
          status: status,
          message: message
        }
      end
    end

    DocumentRequirement = Struct.new(:document_type, :label, :description, :uploaded, :documents) do
      def uploaded?
        !!uploaded
      end

      def missing?
        !uploaded?
      end

      def to_h
        {
          document_type: document_type,
          label: label,
          description: description,
          uploaded: uploaded?,
          uploaded_count: documents.size
        }
      end
    end

    Result = Struct.new(
      :jurisdiction,
      :checks,
      :filing_deadline_date,
      :title_fee_cents,
      :document_requirements
    ) do
      def required_checks
        checks.select(&:required)
      end

      def passed_checks
        required_checks.select(&:passed?)
      end

      def failed_checks
        required_checks.select(&:failed?)
      end

      def passed?
        failed_checks.empty? && required_checks.any? && documents_complete?
      end

      def passed_count
        passed_checks.size
      end

      def failed_count
        failed_checks.size
      end

      def total_required_count
        required_checks.size
      end

      def uploaded_required_documents
        Array(document_requirements).select(&:uploaded?)
      end

      def missing_documents
        Array(document_requirements).select(&:missing?)
      end

      def uploaded_required_document_count
        uploaded_required_documents.size
      end

      def total_required_document_count
        Array(document_requirements).size
      end

      def documents_complete?
        missing_documents.empty?
      end

      def to_h
        {
          jurisdiction_code: jurisdiction.code,
          jurisdiction_name: jurisdiction.name,
          country: jurisdiction.country,
          agency: jurisdiction.agency,
          passed: passed?,
          passed_count: passed_count,
          failed_count: failed_count,
          total_required_count: total_required_count,
          documents_complete: documents_complete?,
          uploaded_required_document_count: uploaded_required_document_count,
          total_required_document_count: total_required_document_count,
          filing_deadline_date: filing_deadline_date ? filing_deadline_date.iso8601 : nil,
          title_fee_cents: title_fee_cents,
          checks: checks.map(&:to_h),
          document_requirements: Array(document_requirements).map(&:to_h)
        }
      end
    end

    attr_reader :title_transfer, :rule

    def initialize(title_transfer)
      @title_transfer = title_transfer
      @rule = Ruleset.find(title_transfer.jurisdiction_code)
    end

    def call
      raise ArgumentError, "Unknown jurisdiction: #{title_transfer.jurisdiction_code}" unless rule

      @uploaded_by_type = load_uploaded_documents_by_type
      doc_requirements = evaluate_document_requirements

      checks = [
        check_title_application,
        check_title_document,
        check_bill_of_sale,
        check_odometer_disclosure,
        check_notarization,
        check_lien_release,
        check_vin_inspection,
        check_safety_inspection,
        check_proof_of_insurance,
        check_customs_riv,
        check_emissions_ev_exemption,
        check_filing_deadline
      ]

      Result.new(rule, checks, filing_deadline_date, rule.title_fee_cents, doc_requirements)
    end

    private

    def document_uploaded?(document_type)
      (@uploaded_by_type[document_type.to_s] || []).any?
    end

    def load_uploaded_documents_by_type
      uploaded_docs = if title_transfer.persisted? && !title_transfer.vehicle_id_changed?
                        persisted_docs = title_transfer.documents.without_file_data.recent.to_a
                        unsaved_docs = title_transfer.documents.target.select(&:new_record?)
                        persisted_docs + unsaved_docs
                      elsif title_transfer.persisted?
                        title_transfer.documents.target.select(&:new_record?)
                      else
                        title_transfer.documents.to_a
                      end
      uploaded_docs.group_by(&:document_type)
    end

    def applicable_filing_deadline_days
      rule.filing_deadline_days_for(title_transfer.title_type)
    end

    def filing_deadline_date
      return nil unless title_transfer.purchase_date
      if rule.business_days_deadline?
        add_business_days(title_transfer.purchase_date, applicable_filing_deadline_days)
      else
        title_transfer.purchase_date + applicable_filing_deadline_days.days
      end
    end

    def add_business_days(start_date, business_days)
      date = start_date
      remaining = business_days
      while remaining > 0
        date += 1.day
        remaining -= 1 unless date.saturday? || date.sunday?
      end
      date
    end

    def check_title_application
      primary_form = rule.required_forms.first
      label = primary_form.present? ? "#{rule.name} Title Application (#{primary_form})" : "#{rule.name} Title Application"
      if document_uploaded?('title_application')
        Check.new(:title_application, label, true, 'passed',
                  "#{label} uploaded on file for #{rule.agency}.")
      else
        Check.new(:title_application, label, true, 'failed',
                  "#{label} must be uploaded before submitting to #{rule.agency}.")
      end
    end

    def check_title_document
      doc_type = title_transfer.title_type == 'existing_title' ? 'existing_title_document' : 'mso_document'
      doc_name = title_transfer.title_type == 'mso' ? 'Manufacturer Statement of Origin (MSO)' : 'Existing Certificate of Title'
      if document_uploaded?(doc_type)
        Check.new(:title_document, 'Ownership Document (MSO / Title)', true, 'passed',
                  "#{doc_name} uploaded on file for #{rule.name} transfer.")
      else
        Check.new(:title_document, 'Ownership Document (MSO / Title)', true, 'failed',
                  "#{doc_name} must be uploaded before submitting to #{rule.agency}.")
      end
    end

    def check_bill_of_sale
      return not_applicable(:bill_of_sale, 'Dealer Bill of Sale', "Not required by #{rule.name}.") unless rule.bill_of_sale_required

      if document_uploaded?('bill_of_sale')
        Check.new(:bill_of_sale, 'Dealer Bill of Sale', true, 'passed',
                  "Signed dealer bill of sale uploaded for #{rule.name}.")
      else
        Check.new(:bill_of_sale, 'Dealer Bill of Sale', true, 'failed',
                  "#{rule.agency} requires a signed dealer bill of sale document.")
      end
    end

    def check_odometer_disclosure
      return not_applicable(:odometer_disclosure, 'Odometer Disclosure Statement', "Not required by #{rule.name}.") unless rule.odometer_disclosure_required

      if document_uploaded?('odometer_disclosure') && title_transfer.odometer_reading.present?
        Check.new(:odometer_disclosure, 'Odometer Disclosure Statement', true, 'passed',
                  "Odometer disclosure uploaded (#{title_transfer.odometer_reading} mi recorded).")
      else
        Check.new(:odometer_disclosure, 'Odometer Disclosure Statement', true, 'failed',
                  "Signed odometer disclosure statement must be uploaded for #{rule.agency}.")
      end
    end

    def check_notarization
      unless rule.notarization_required
        return not_applicable(:notarization, 'Notarized Title Assignment',
                              "#{rule.name} does not require notarization for dealer-to-buyer transfers.")
      end

      if document_uploaded?('notarized_title')
        Check.new(:notarization, 'Notarized Title Assignment', true, 'passed',
                  "Notarized title assignment uploaded per #{rule.name} statute.")
      else
        Check.new(:notarization, 'Notarized Title Assignment', true, 'failed',
                  "#{rule.name} requires a notarized title assignment / application document.")
      end
    end

    def check_lien_release
      unless title_transfer.has_lien?
        return not_applicable(:lien_release, 'Lien Release / Payoff Verification',
                              'Vehicle has no active lien reported.')
      end

      if document_uploaded?('lien_release')
        lienholder = title_transfer.lienholder_name.presence || 'recorded lienholder'
        Check.new(:lien_release, 'Lien Release / Payoff Verification', true, 'passed',
                  "Lien release document uploaded for #{lienholder}.")
      else
        Check.new(:lien_release, 'Lien Release / Payoff Verification', true, 'failed',
                  "Active lien reported; #{rule.agency} requires a lien release document before transfer.")
      end
    end

    def check_vin_inspection
      unless rule.vin_inspection_required
        return not_applicable(:vin_inspection, 'Physical VIN Verification / Inspection',
                              "#{rule.name} does not mandate a separate physical VIN inspection for standard dealer transfers.")
      end

      if document_uploaded?('vin_inspection')
        Check.new(:vin_inspection, 'Physical VIN Verification / Inspection', true, 'passed',
                  "Physical VIN inspection certificate uploaded for #{rule.name}.")
      else
        Check.new(:vin_inspection, 'Physical VIN Verification / Inspection', true, 'failed',
                  "#{rule.agency} requires a physical VIN verification / inspection certificate document.")
      end
    end

    def check_safety_inspection
      unless rule.safety_inspection_required
        return not_applicable(:safety_inspection, 'State / Provincial Safety Inspection',
                              "#{rule.name} does not require a state/provincial safety inspection for title transfer.")
      end

      if document_uploaded?('safety_inspection')
        Check.new(:safety_inspection, 'State / Provincial Safety Inspection', true, 'passed',
                  "Safety inspection certificate uploaded for #{rule.name}.")
      else
        Check.new(:safety_inspection, 'State / Provincial Safety Inspection', true, 'failed',
                  "#{rule.agency} requires a valid safety inspection certificate document.")
      end
    end

    def check_proof_of_insurance
      unless rule.proof_of_insurance_required
        return not_applicable(:proof_of_insurance, 'Buyer Proof of Insurance',
                              "#{rule.name} does not mandate proof of insurance at registration/title filing.")
      end

      if document_uploaded?('proof_of_insurance')
        Check.new(:proof_of_insurance, 'Buyer Proof of Insurance', true, 'passed',
                  "Buyer proof of insurance uploaded for #{rule.name}.")
      else
        Check.new(:proof_of_insurance, 'Buyer Proof of Insurance', true, 'failed',
                  "#{rule.agency} requires buyer proof of insurance prior to title/tag issuance.")
      end
    end

    def check_customs_riv
      unless rule.customs_riv_required
        return not_applicable(:customs_riv, 'Canada Customs / RIV Form 1 Import Clearance',
                              'Domestic US transfer — Canadian federal import clearance not applicable.')
      end

      if document_uploaded?('customs_riv')
        Check.new(:customs_riv, 'Canada Customs / RIV Form 1 Import Clearance', true, 'passed',
                  "CBSA customs clearance and Transport Canada RIV Form 1 uploaded for #{rule.name}.")
      else
        Check.new(:customs_riv, 'Canada Customs / RIV Form 1 Import Clearance', true, 'failed',
                  "Cross-border dealer sale to #{rule.name} requires CBSA clearance and Transport Canada RIV Form 1.")
      end
    end

    def check_emissions_ev_exemption
      if rule.emissions_ev_exempt
        Check.new(:emissions, 'Emissions / Smog Compliance', false, 'not_applicable',
                  "Exempt in #{rule.name}: battery-electric vehicles are exempt from emissions/smog testing.")
      else
        Check.new(:emissions, 'Emissions / Smog Compliance', false, 'not_applicable',
                  'No emissions certificate required.')
      end
    end

    def check_filing_deadline
      deadline = filing_deadline_date
      return Check.new(:filing_deadline, 'Statutory Filing Window', true, 'failed', 'Purchase date is required to calculate filing deadline.') unless deadline

      reference_date = title_transfer.completed_at ? title_transfer.completed_at.to_date : Date.current
      if title_transfer.purchase_date > reference_date
        return Check.new(:filing_deadline, 'Statutory Filing Window', true, 'failed',
                         "Purchase date (#{title_transfer.purchase_date.strftime('%b %d, %Y')}) is in the future; transfer cannot be completed before the sale date.")
      end

      unit_label = rule.business_days_deadline? ? 'business-day' : 'day'
      if reference_date <= deadline
        days_remaining = (deadline - reference_date).to_i
        Check.new(:filing_deadline, 'Statutory Filing Window', true, 'passed',
                  "Within #{rule.name}'s #{applicable_filing_deadline_days}-#{unit_label} filing window (due #{deadline.strftime('%b %d, %Y')}; #{days_remaining} days remaining).")
      else
        days_overdue = (reference_date - deadline).to_i
        Check.new(:filing_deadline, 'Statutory Filing Window', true, 'failed',
                  "Past #{rule.name}'s #{applicable_filing_deadline_days}-#{unit_label} dealer filing deadline (was due #{deadline.strftime('%b %d, %Y')}, #{days_overdue} days overdue).")
      end
    end

    def evaluate_document_requirements
      rule.required_documents(title_type: title_transfer.title_type, has_lien: title_transfer.has_lien?).map do |spec|
        docs = @uploaded_by_type[spec[:document_type]] || []
        DocumentRequirement.new(
          spec[:document_type],
          spec[:label],
          spec[:description],
          docs.any?,
          docs
        )
      end
    end

    def not_applicable(key, label, message)
      Check.new(key, label, false, 'not_applicable', message)
    end
  end
end
