require 'rails_helper'

RSpec.describe TitleTransfers::Ruleset do
  let(:expected_us_states) do
    %w[
      AL AK AZ AR CA CO CT DE FL GA
      HI ID IL IN IA KS KY LA ME MD
      MA MI MN MS MO MT NE NV NH NJ
      NM NY NC ND OH OK OR PA RI SC
      SD TN TX UT VT VA WA WV WI WY
    ]
  end

  let(:expected_canadian_jurisdictions) do
    %w[AB BC MB NB NL NS NT NU ON PE QC SK YT]
  end

  describe '.all' do
    it 'contains all 50 US states and all 13 Canadian provinces and territories' do
      expect(described_class.us_states.map(&:code)).to match_array(expected_us_states)
      expect(described_class.canadian_provinces.map(&:code)).to match_array(expected_canadian_jurisdictions)
      expect(described_class.all.size).to eq(63)
    end

    it 'defines valid governing metadata for every jurisdiction' do
      described_class.all.each do |rule|
        expect(rule.name).to be_present, "Missing name for #{rule.code}"
        expect(rule.agency).to be_present, "Missing agency for #{rule.code}"
        expect(rule.filing_deadline_days).to be > 0, "Invalid deadline for #{rule.code}"
        expect(rule.title_fee_cents).to be >= 0, "Invalid fee for #{rule.code}"
        expect(%w[mandatory optional paper_only]).to include(rule.electronic_filing)
        expect(rule.required_forms).to be_an(Array).and be_present
        expect(rule.notes).to be_present
      end
    end
  end

  describe 'jurisdiction-specific rules' do
    it 'marks notarization required for states like OH, NC, PA, KY, LA, MT, OK, WY' do
      %w[OH NC PA KY LA MT OK WY].each do |code|
        expect(described_class.find(code).notarization_required).to be(true), "Expected #{code} to require notarization"
      end
      expect(described_class.find('CA').notarization_required).to be(false)
      expect(described_class.find('TX').notarization_required).to be(false)
    end

    it 'requires Canada customs / RIV Form 1 for every Canadian province and territory' do
      described_class.canadian_provinces.each do |rule|
        expect(rule.customs_riv_required).to be(true), "Expected #{rule.code} to require customs/RIV"
        expect(rule.currency_code).to eq('CAD')
      end
    end

    it 'does not require proof of insurance in New Hampshire' do
      expect(described_class.find('NH').proof_of_insurance_required).to be(false)
    end

    it 'is case-insensitive on lookup and returns nil for unknown codes' do
      expect(described_class.find('ca').name).to eq('California')
      expect(described_class.find('on').name).to eq('Ontario')
      expect(described_class.find('ZZ')).to be_nil
    end
  end
end
