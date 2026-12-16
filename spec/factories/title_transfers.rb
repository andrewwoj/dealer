FactoryGirl.define do
  factory :title_transfer do
    association :vehicle
    buyer_name 'Jordan Patel'
    buyer_email 'jordan.patel@example.com'
    buyer_phone '555-234-5678'
    buyer_address '7373 Gateway Blvd'
    buyer_city 'Newark'
    jurisdiction_code 'CA'
    buyer_postal_code '94560'
    purchase_date { Date.current }
    sale_price_cents 7_890_000
    odometer_reading 19
    title_type 'mso'
    has_lien false
    title_document_verified true
    bill_of_sale_signed true
    odometer_disclosure_signed true
    notarization_completed false
    lien_release_verified false
    vin_inspection_completed false
    safety_inspection_completed false
    proof_of_insurance_verified true
    customs_riv_cleared false

    trait :with_required_documents do
      after(:build) do |transfer|
        rule = transfer.rule
        next unless rule

        rule.required_documents(title_type: transfer.title_type, has_lien: transfer.has_lien?).each do |spec|
          transfer.documents.build(
            document_type: spec[:document_type],
            filename: "#{spec[:document_type]}.pdf",
            content_type: 'application/pdf',
            byte_size: 16,
            file_data: '%PDF-1.4 sample!'
          )
        end
      end
    end
  end

  factory :title_transfer_document do
    association :title_transfer
    document_type 'title_application'
    filename 'application.pdf'
    content_type 'application/pdf'
    byte_size 16
    file_data '%PDF-1.4 sample!'
  end
end

# == Schema Information
#
# Table name: title_transfers
#
#  id                          :integer          not null, primary key
#  vehicle_id                  :integer          not null
#  buyer_name                  :string           not null
#  buyer_email                 :string
#  buyer_phone                 :string
#  buyer_address               :string           not null
#  buyer_city                  :string           not null
#  jurisdiction_code           :string           not null
#  buyer_postal_code           :string           not null
#  purchase_date               :date             not null
#  sale_price_cents            :integer          not null
#  odometer_reading            :integer          not null
#  title_type                  :string           default("mso"), not null
#  has_lien                    :boolean          default(FALSE), not null
#  lienholder_name             :string
#  title_document_verified     :boolean          default(FALSE), not null
#  bill_of_sale_signed         :boolean          default(FALSE), not null
#  odometer_disclosure_signed  :boolean          default(FALSE), not null
#  notarization_completed      :boolean          default(FALSE), not null
#  lien_release_verified       :boolean          default(FALSE), not null
#  vin_inspection_completed    :boolean          default(FALSE), not null
#  safety_inspection_completed :boolean          default(FALSE), not null
#  proof_of_insurance_verified :boolean          default(FALSE), not null
#  customs_riv_cleared         :boolean          default(FALSE), not null
#  status                      :string           default("pending_requirements"), not null
#  filing_deadline             :date
#  title_fee_cents             :integer          default(0), not null
#  compliance_summary          :text
#  completed_at                :datetime
#  notes                       :text
#  created_at                  :datetime         not null
#  updated_at                  :datetime         not null
#
# Indexes
#
#  index_title_transfers_on_jurisdiction_code  (jurisdiction_code)
#  index_title_transfers_on_status             (status)
#  index_title_transfers_on_vehicle_id         (vehicle_id)
#
