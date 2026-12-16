require 'rails_helper'

RSpec.describe TitleTransfers::RuleEvaluator do
  let(:vehicle) { build(:vehicle) }

  def build_doc(transfer, doc_type)
    transfer.documents.build(
      document_type: doc_type,
      filename: "#{doc_type}.pdf",
      content_type: 'application/pdf',
      byte_size: 16,
      file_data: '%PDF-1.4 sample!'
    )
  end

  describe '#call' do
    it 'passes California when all required California documents are uploaded and filing window is met' do
      transfer = build(:title_transfer, :with_required_documents, vehicle: vehicle, jurisdiction_code: 'CA')
      result = described_class.new(transfer).call

      expect(result.passed?).to be(true)
      expect(result.failed_count).to eq(0)
      expect(result.documents_complete?).to be(true)
      expect(result.filing_deadline_date).to eq(transfer.purchase_date + 20.days)
      expect(result.title_fee_cents).to eq(2300)
    end

    it 'blocks completion when required state documents have not been uploaded' do
      transfer = build(:title_transfer, vehicle: vehicle, jurisdiction_code: 'CA')
      result = described_class.new(transfer).call

      expect(result.passed?).to be(false)
      expect(result.documents_complete?).to be(false)
      expect(result.failed_checks.map(&:key)).to contain_exactly(
        :title_application,
        :title_document,
        :bill_of_sale,
        :odometer_disclosure,
        :proof_of_insurance
      )
      expect(result.missing_documents.map(&:document_type)).to contain_exactly(
        'title_application',
        'mso_document',
        'bill_of_sale',
        'odometer_disclosure',
        'proof_of_insurance'
      )
    end

    it 'does not allow a previously uploaded MSO to satisfy an existing-title requirement after title_type changes' do
      transfer = build(:title_transfer, :with_required_documents, vehicle: vehicle, jurisdiction_code: 'CA', title_type: 'mso')
      transfer.title_type = 'existing_title'

      result = described_class.new(transfer).call
      expect(result.passed?).to be(false)
      expect(result.missing_documents.map(&:document_type)).to eq(['existing_title_document'])
      expect(result.failed_checks.map(&:key)).to eq([:title_document])
    end

    it 'dynamically varies required documents by state, province, and lien status' do
      nh_transfer = build(:title_transfer, vehicle: vehicle, jurisdiction_code: 'NH')
      oh_transfer = build(:title_transfer, vehicle: vehicle, jurisdiction_code: 'OH', has_lien: true, lienholder_name: 'Lucid Financial')
      on_transfer = build(:title_transfer, vehicle: vehicle, jurisdiction_code: 'ON')

      nh_types = described_class.new(nh_transfer).call.document_requirements.map(&:document_type)
      oh_types = described_class.new(oh_transfer).call.document_requirements.map(&:document_type)
      on_types = described_class.new(on_transfer).call.document_requirements.map(&:document_type)

      expect(nh_types).not_to include('proof_of_insurance')
      expect(nh_types).to include('safety_inspection')

      expect(oh_types).to include('notarized_title', 'vin_inspection', 'lien_release')
      expect(oh_types).not_to include('customs_riv')

      expect(on_types).to include('customs_riv', 'vin_inspection', 'safety_inspection')
      expect(on_types).not_to include('notarized_title')
    end

    it 'fails Ohio when notarized title and physical VIN inspection documents are missing' do
      transfer = build(:title_transfer, vehicle: vehicle, jurisdiction_code: 'OH')
      %w[title_application mso_document bill_of_sale odometer_disclosure proof_of_insurance].each do |type|
        build_doc(transfer, type)
      end

      result = described_class.new(transfer).call

      expect(result.passed?).to be(false)
      expect(result.failed_checks.map(&:key)).to contain_exactly(:notarization, :vin_inspection)
    end

    it 'passes Ohio once all required Ohio documents are uploaded' do
      transfer = build(:title_transfer, :with_required_documents, vehicle: vehicle, jurisdiction_code: 'OH')
      result = described_class.new(transfer).call

      expect(result.passed?).to be(true)
    end

    it 'evaluates Ontario (Canada) requirements including RIV Form 1, VIN inspection, and safety inspection' do
      transfer = build(:title_transfer, vehicle: vehicle, jurisdiction_code: 'ON')
      %w[title_application mso_document bill_of_sale odometer_disclosure proof_of_insurance].each do |type|
        build_doc(transfer, type)
      end

      result = described_class.new(transfer).call

      expect(result.passed?).to be(false)
      expect(result.failed_checks.map(&:key)).to contain_exactly(:vin_inspection, :safety_inspection, :customs_riv)
      expect(result.filing_deadline_date).to eq(transfer.purchase_date + 6.days)
    end

    it 'requires lien release document when has_lien is true' do
      transfer = build(
        :title_transfer,
        vehicle: vehicle,
        jurisdiction_code: 'TX',
        has_lien: true,
        lienholder_name: 'Lucid Financial'
      )
      %w[title_application mso_document bill_of_sale odometer_disclosure proof_of_insurance].each do |type|
        build_doc(transfer, type)
      end

      result = described_class.new(transfer).call

      expect(result.passed?).to be(false)
      expect(result.failed_checks.map(&:key)).to eq([:lien_release])
    end

    it 'does not require proof of insurance in New Hampshire' do
      transfer = build(:title_transfer, :with_required_documents, vehicle: vehicle, jurisdiction_code: 'NH')
      result = described_class.new(transfer).call

      expect(result.passed?).to be(true)
      insurance_check = result.checks.find { |c| c.key == :proof_of_insurance }
      expect(insurance_check.status).to eq('not_applicable')
    end

    it 'flags an overdue statutory filing window' do
      transfer = build(
        :title_transfer,
        :with_required_documents,
        vehicle: vehicle,
        jurisdiction_code: 'WI',
        purchase_date: Date.current - 15.days
      )
      result = described_class.new(transfer).call

      expect(result.passed?).to be(false)
      expect(result.failed_checks.map(&:key)).to include(:filing_deadline)
    end

    it 'excludes weekends for business-day filing windows like Minnesota, Mississippi, and Wisconsin' do
      transfer = build(
        :title_transfer,
        :with_required_documents,
        vehicle: vehicle,
        jurisdiction_code: 'WI',
        purchase_date: Date.new(2026, 12, 4)
      )
      result = described_class.new(transfer).call

      expect(result.filing_deadline_date).to eq(Date.new(2026, 12, 15))
    end

    it 'applies California 30-day filing window for used vehicles with existing titles' do
      transfer = build(
        :title_transfer,
        :with_required_documents,
        vehicle: vehicle,
        jurisdiction_code: 'CA',
        title_type: 'existing_title',
        purchase_date: Date.current - 25.days
      )
      result = described_class.new(transfer).call

      expect(result.passed?).to be(true)
      expect(result.filing_deadline_date).to eq(transfer.purchase_date + 30.days)
    end

    it 'fails the filing window check when purchase_date is in the future' do
      transfer = build(
        :title_transfer,
        :with_required_documents,
        vehicle: vehicle,
        jurisdiction_code: 'CA',
        purchase_date: Date.current + 3.days
      )
      result = described_class.new(transfer).call

      expect(result.passed?).to be(false)
      expect(result.failed_checks.map(&:key)).to eq([:filing_deadline])
    end
  end
end
