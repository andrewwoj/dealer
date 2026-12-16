class CreateTitleTransfers < ActiveRecord::Migration[5.1]
  def change
    create_table :title_transfers do |t|
      t.references :vehicle, null: false, foreign_key: true, index: true
      t.string :buyer_name, null: false
      t.string :buyer_email
      t.string :buyer_phone
      t.string :buyer_address, null: false
      t.string :buyer_city, null: false
      t.string :jurisdiction_code, null: false
      t.string :buyer_postal_code, null: false
      t.date :purchase_date, null: false
      t.integer :sale_price_cents, null: false
      t.integer :odometer_reading, null: false
      t.string :title_type, null: false, default: 'mso'
      t.boolean :has_lien, null: false, default: false
      t.string :lienholder_name

      t.boolean :title_document_verified, null: false, default: false
      t.boolean :bill_of_sale_signed, null: false, default: false
      t.boolean :odometer_disclosure_signed, null: false, default: false
      t.boolean :notarization_completed, null: false, default: false
      t.boolean :lien_release_verified, null: false, default: false
      t.boolean :vin_inspection_completed, null: false, default: false
      t.boolean :safety_inspection_completed, null: false, default: false
      t.boolean :proof_of_insurance_verified, null: false, default: false
      t.boolean :customs_riv_cleared, null: false, default: false

      t.string :status, null: false, default: 'pending_requirements'
      t.date :filing_deadline
      t.integer :title_fee_cents, null: false, default: 0
      t.text :compliance_summary
      t.datetime :completed_at
      t.text :notes

      t.timestamps
    end

    add_index :title_transfers, :jurisdiction_code
    add_index :title_transfers, :status
  end
end
