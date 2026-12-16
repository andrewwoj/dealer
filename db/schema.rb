# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# Note that this schema.rb definition is the authoritative source for your
# database schema. If you need to create the application database on another
# system, you should be using db:schema:load, not running all the migrations
# from scratch. The latter is a flawed and unsustainable approach (the more migrations
# you'll amass, the slower it'll run and the greater likelihood for issues).
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema.define(version: 20261216160000) do

  # These are extensions that must be enabled in order to support this database
  enable_extension "plpgsql"

  create_table "contacts", id: :serial, force: :cascade do |t|
    t.string "name"
    t.string "email"
    t.string "subject"
    t.text "message"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "images", id: :serial, force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "image_file_name"
    t.string "image_content_type"
    t.integer "image_file_size"
    t.datetime "image_updated_at"
    t.integer "vehicle_id", null: false
    t.string "direct_upload_url", null: false
    t.boolean "processed", default: false, null: false
    t.boolean "primary", default: false
    t.index ["vehicle_id"], name: "index_images_on_vehicle_id"
  end

  create_table "title_transfer_documents", force: :cascade do |t|
    t.bigint "title_transfer_id", null: false
    t.string "document_type", null: false
    t.string "filename", null: false
    t.string "content_type", null: false
    t.integer "byte_size", null: false
    t.binary "file_data", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["title_transfer_id", "document_type"], name: "index_title_transfer_docs_on_transfer_and_type"
    t.index ["title_transfer_id"], name: "index_title_transfer_documents_on_title_transfer_id"
  end

  create_table "title_transfers", force: :cascade do |t|
    t.bigint "vehicle_id", null: false
    t.string "buyer_name", null: false
    t.string "buyer_email"
    t.string "buyer_phone"
    t.string "buyer_address", null: false
    t.string "buyer_city", null: false
    t.string "jurisdiction_code", null: false
    t.string "buyer_postal_code", null: false
    t.date "purchase_date", null: false
    t.integer "sale_price_cents", null: false
    t.integer "odometer_reading", null: false
    t.string "title_type", default: "mso", null: false
    t.boolean "has_lien", default: false, null: false
    t.string "lienholder_name"
    t.boolean "title_document_verified", default: false, null: false
    t.boolean "bill_of_sale_signed", default: false, null: false
    t.boolean "odometer_disclosure_signed", default: false, null: false
    t.boolean "notarization_completed", default: false, null: false
    t.boolean "lien_release_verified", default: false, null: false
    t.boolean "vin_inspection_completed", default: false, null: false
    t.boolean "safety_inspection_completed", default: false, null: false
    t.boolean "proof_of_insurance_verified", default: false, null: false
    t.boolean "customs_riv_cleared", default: false, null: false
    t.string "status", default: "pending_requirements", null: false
    t.date "filing_deadline"
    t.integer "title_fee_cents", default: 0, null: false
    t.text "compliance_summary"
    t.datetime "completed_at"
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["jurisdiction_code"], name: "index_title_transfers_on_jurisdiction_code"
    t.index ["status"], name: "index_title_transfers_on_status"
    t.index ["vehicle_id"], name: "index_title_transfers_on_vehicle_id"
  end

  create_table "users", id: :serial, force: :cascade do |t|
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.integer "sign_in_count", default: 0, null: false
    t.datetime "current_sign_in_at"
    t.datetime "last_sign_in_at"
    t.inet "current_sign_in_ip"
    t.inet "last_sign_in_ip"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.string "name"
    t.string "confirmation_token"
    t.datetime "confirmed_at"
    t.datetime "confirmation_sent_at"
    t.string "unconfirmed_email"
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
  end

  create_table "vehicles", id: :serial, force: :cascade do |t|
    t.string "vin", null: false
    t.integer "year", null: false
    t.string "make", null: false
    t.string "model", null: false
    t.string "trim"
    t.integer "mileage"
    t.string "exterior_color"
    t.string "interior_color"
    t.string "transmission"
    t.string "body_style"
    t.string "drivetrain"
    t.string "engine"
    t.text "options"
    t.text "comments"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "asking_price_cents"
    t.boolean "active", default: true
  end

  add_foreign_key "images", "vehicles"
  add_foreign_key "title_transfer_documents", "title_transfers"
  add_foreign_key "title_transfers", "vehicles"
end
