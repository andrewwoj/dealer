require 'rails_helper'

RSpec.describe TitleTransfer, type: :model do
  it 'is valid with valid attributes' do
    expect(build(:title_transfer)).to be_valid
  end

  it 'normalizes lowercase jurisdiction_code' do
    transfer = build(:title_transfer, jurisdiction_code: 'tx')
    expect(transfer).to be_valid
    expect(transfer.jurisdiction_code).to eq('TX')
  end

  it 'rejects unsupported jurisdiction codes' do
    transfer = build(:title_transfer, jurisdiction_code: 'ZZ')
    expect(transfer).not_to be_valid
    expect(transfer.errors[:jurisdiction_code]).to include('is not a supported US state or Canadian province/territory')
  end

  it 'requires lienholder_name when has_lien is true' do
    transfer = build(:title_transfer, has_lien: true, lienholder_name: '')
    expect(transfer).not_to be_valid
    expect(transfer.errors[:lienholder_name]).to be_present
  end

  it 'requires positive sale_price' do
    transfer = build(:title_transfer, sale_price_cents: 0)
    expect(transfer).not_to be_valid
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
