class TitleTransfer < ApplicationRecord
  TITLE_TYPES = %w[mso existing_title].freeze
  STATUSES = %w[pending_requirements compliant completed].freeze

  belongs_to :vehicle
  has_many :documents, class_name: 'TitleTransferDocument', dependent: :destroy

  monetize :sale_price_cents, numericality: { greater_than: 0 }
  monetize :title_fee_cents, numericality: { greater_than_or_equal_to: 0 }

  before_validation :normalize_jurisdiction_code

  validates :vehicle, presence: true
  validates :buyer_name, :buyer_address, :buyer_city, :buyer_postal_code, presence: true
  validates :jurisdiction_code, presence: true
  validates :purchase_date, presence: true
  validates :odometer_reading, presence: true,
                               numericality: { only_integer: true, greater_than_or_equal_to: 0, less_than: 1_000_000 }
  validates :title_type, inclusion: { in: TITLE_TYPES }
  validates :status, inclusion: { in: STATUSES }
  validates :lienholder_name, presence: true, if: :has_lien?
  validate :jurisdiction_must_exist

  scope :recent, -> { order(created_at: :desc) }
  scope :by_status, ->(status) { where(status: status) if status.present? }
  scope :by_jurisdiction, ->(code) { where(jurisdiction_code: code.to_s.upcase) if code.present? }

  def rule
    TitleTransfers::Ruleset.find(jurisdiction_code)
  end

  def evaluate_rules
    TitleTransfers::RuleEvaluator.new(self).call
  end

  def pending_requirements?
    status == 'pending_requirements'
  end

  def compliant?
    status == 'compliant'
  end

  def completed?
    status == 'completed'
  end

  def jurisdiction_name
    rule ? rule.name : jurisdiction_code
  end

  def country_name
    rule ? rule.country_name : nil
  end

  private

  def normalize_jurisdiction_code
    self.jurisdiction_code = jurisdiction_code.to_s.strip.upcase if jurisdiction_code.present?
  end

  def jurisdiction_must_exist
    return if jurisdiction_code.blank?
    return if TitleTransfers::Ruleset.valid_code?(jurisdiction_code)

    errors.add(:jurisdiction_code, 'is not a supported US state or Canadian province/territory')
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
