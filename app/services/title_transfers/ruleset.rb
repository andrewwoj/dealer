module TitleTransfers
  class Ruleset
    CONFIG_PATH = Rails.root.join('config', 'title_transfer_rules.yml').freeze

    class Rule
      ATTRS = %i[
        code name country agency filing_deadline_days used_filing_deadline_days
        filing_deadline_unit electronic_filing title_fee_cents notarization_required
        bill_of_sale_required odometer_disclosure_required lien_release_required
        vin_inspection_required safety_inspection_required
        emissions_ev_exempt proof_of_insurance_required
        temporary_tag_days customs_riv_required required_forms notes
      ].freeze

      attr_reader(*ATTRS)

      def initialize(code, attrs)
        @code = code.to_s.upcase
        @name = attrs.fetch('name')
        @country = attrs.fetch('country')
        @agency = attrs.fetch('agency')
        @filing_deadline_days = attrs.fetch('filing_deadline_days').to_i
        @used_filing_deadline_days = attrs['used_filing_deadline_days'] ? attrs['used_filing_deadline_days'].to_i : nil
        @filing_deadline_unit = attrs.fetch('filing_deadline_unit', 'calendar_days')
        @electronic_filing = attrs.fetch('electronic_filing')
        @title_fee_cents = attrs.fetch('title_fee_cents').to_i
        @notarization_required = !!attrs.fetch('notarization_required')
        @bill_of_sale_required = !!attrs.fetch('bill_of_sale_required')
        @odometer_disclosure_required = !!attrs.fetch('odometer_disclosure_required')
        @lien_release_required = !!attrs.fetch('lien_release_required')
        @vin_inspection_required = !!attrs.fetch('vin_inspection_required')
        @safety_inspection_required = !!attrs.fetch('safety_inspection_required')
        @emissions_ev_exempt = !!attrs.fetch('emissions_ev_exempt')
        @proof_of_insurance_required = !!attrs.fetch('proof_of_insurance_required')
        @temporary_tag_days = attrs.fetch('temporary_tag_days').to_i
        @customs_riv_required = !!attrs.fetch('customs_riv_required')
        @required_forms = Array(attrs.fetch('required_forms')).freeze
        @notes = attrs.fetch('notes')
      end

      def us?
        country == 'US'
      end

      def canada?
        country == 'CA'
      end

      def business_days_deadline?
        filing_deadline_unit == 'business_days'
      end

      def filing_deadline_days_for(title_type)
        if title_type == 'existing_title' && used_filing_deadline_days
          used_filing_deadline_days
        else
          filing_deadline_days
        end
      end

      def country_name
        canada? ? 'Canada' : 'United States'
      end

      def label
        "#{name} (#{code})"
      end

      def currency_code
        canada? ? 'CAD' : 'USD'
      end

      def title_fee_dollars
        title_fee_cents / 100.0
      end

      def required_documents(title_type: 'mso', has_lien: false)
        docs = []
        primary_form = required_forms.first
        app_label = primary_form.present? ? "#{name} Title Application (#{primary_form})" : "#{name} Title Application"
        docs << {
          document_type: 'title_application',
          label: app_label,
          description: "Completed #{agency} title/registration application."
        }

        ownership_type = title_type == 'existing_title' ? 'existing_title_document' : 'mso_document'
        ownership_label = title_type == 'existing_title' ? 'Existing Certificate of Title' : 'Manufacturer Statement of Origin (MSO)'
        docs << {
          document_type: ownership_type,
          label: ownership_label,
          description: "Signed #{ownership_label} assigned from dealer to buyer."
        }

        if bill_of_sale_required
          docs << {
            document_type: 'bill_of_sale',
            label: 'Signed Dealer Bill of Sale',
            description: "Dealer-to-buyer bill of sale required by #{name}."
          }
        end

        if odometer_disclosure_required
          docs << {
            document_type: 'odometer_disclosure',
            label: 'Odometer Disclosure Statement',
            description: "Signed federal/state odometer disclosure required by #{agency}."
          }
        end

        if notarization_required
          docs << {
            document_type: 'notarized_title',
            label: "Notarized Title Assignment (#{name})",
            description: "Notarized title assignment or application required under #{name} statute."
          }
        end

        if has_lien
          docs << {
            document_type: 'lien_release',
            label: 'Lien Release / Payoff Letter',
            description: "Recorded lienholder release required by #{agency} when a lien is present."
          }
        end

        if vin_inspection_required
          docs << {
            document_type: 'vin_inspection',
            label: "Physical VIN Inspection Certificate (#{name})",
            description: "Completed physical VIN verification form required by #{agency}."
          }
        end

        if safety_inspection_required
          docs << {
            document_type: 'safety_inspection',
            label: "Safety Inspection Certificate (#{name})",
            description: "Valid #{name} safety inspection certificate."
          }
        end

        if proof_of_insurance_required
          docs << {
            document_type: 'proof_of_insurance',
            label: 'Buyer Proof of Insurance',
            description: "Active buyer auto insurance card or binder required by #{name}."
          }
        end

        if customs_riv_required
          docs << {
            document_type: 'customs_riv',
            label: 'Canada Customs (CBSA) & RIV Form 1',
            description: "CBSA clearance and Transport Canada RIV Form 1 required for #{name} import."
          }
        end

        docs
      end

      def to_h
        ATTRS.each_with_object({}) do |attr, hash|
          hash[attr] = public_send(attr)
        end.merge(
          country_name: country_name,
          currency_code: currency_code,
          label: label,
          required_documents: required_documents
        )
      end
    end

    class << self
      def all
        @all ||= load_rules
      end

      def reload!
        @all = nil
        @by_code = nil
        all
      end

      def by_code
        @by_code ||= all.each_with_object({}) { |rule, map| map[rule.code] = rule }
      end

      def find(code)
        return nil if code.blank?
        by_code[code.to_s.strip.upcase]
      end

      def codes
        by_code.keys
      end

      def valid_code?(code)
        find(code).present?
      end

      def us_states
        all.select(&:us?)
      end

      def canadian_provinces
        all.select(&:canada?)
      end

      def grouped_options_for_select
        [
          ['United States (50 States)', us_states.map { |r| [r.label, r.code] }],
          ['Canada (Provinces & Territories)', canadian_provinces.map { |r| [r.label, r.code] }]
        ]
      end

      private

      def load_rules
        raw = YAML.safe_load(File.read(CONFIG_PATH))
        jurisdictions = raw.fetch('jurisdictions')
        jurisdictions.map { |code, attrs| Rule.new(code, attrs) }.freeze
      end
    end
  end
end
