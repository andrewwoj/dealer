require 'rails_helper'

RSpec.feature 'Title transfers', type: :feature do
  let!(:vehicle) do
    create(:vehicle, year: 2026, make: 'Lucid', model: 'Air', trim: 'Touring', asking_price_cents: 7_890_000, mileage: 19)
  end
  let(:admin) { create(:admin) }

  scenario 'signed-out visitors cannot access title transfers or see title transfer links' do
    visit vehicle_path(vehicle)
    expect(page).not_to have_link('Title Transfers')
    expect(page).not_to have_link('Start Title Transfer')

    visit title_transfers_path
    expect(current_path).to eq(new_user_session_path)
  end

  scenario 'start a title transfer from a vehicle, resolve Ohio-specific rules, and complete transfer' do
    login_as(admin, scope: :user)
    visit vehicle_path(vehicle)
    click_link 'Start Title Transfer'

    fill_in 'Buyer Full Legal Name', with: 'Taylor Brooks'
    fill_in 'Street Address', with: '250 High St'
    fill_in 'City', with: 'Columbus'
    select 'Ohio (OH)', from: 'State / Canadian Province'
    fill_in 'ZIP / Postal Code', with: '43215'

    check 'Ownership Document (MSO or Existing Title) Verified on File'
    check 'Dealer Bill of Sale Signed by Dealer & Buyer'
    check 'Odometer Disclosure Statement Signed'
    check 'Buyer Proof of Insurance Verified'

    click_button 'Run Ruleset Check & Save'

    expect(page).to have_content('Pending Requirements')
    expect(page).to have_content('Ohio Bureau of Motor Vehicles')
    expect(page).to have_content('2 required Ohio rule(s)')

    click_link 'Update Compliance Checklist'
    check 'Notarized Title Assignment / Application Completed'
    check 'Physical VIN Verification / Inspection Completed'
    click_button 'Run Ruleset Check & Save'

    expect(page).to have_content('Compliant — Ready to Complete')
    click_button 'Complete Title Transfer'

    expect(page).to have_content('Transfer completed')
    expect(vehicle.reload.active).to be(false)
  end

  scenario 'check a cross-border Canada (Ontario) transfer against provincial and RIV rules' do
    login_as(admin, scope: :user)
    visit new_title_transfer_path(vehicle_id: vehicle.id)

    fill_in 'Buyer Full Legal Name', with: 'Claire Tremblay'
    fill_in 'Street Address', with: '100 King St W'
    fill_in 'City', with: 'Toronto'
    select 'Ontario (ON)', from: 'State / Canadian Province'
    fill_in 'ZIP / Postal Code', with: 'M5X 1A9'

    check 'Ownership Document (MSO or Existing Title) Verified on File'
    check 'Dealer Bill of Sale Signed by Dealer & Buyer'
    check 'Odometer Disclosure Statement Signed'
    check 'Buyer Proof of Insurance Verified'

    click_button 'Run Ruleset Check & Save'

    expect(page).to have_content('Ontario Ministry of Transportation')
    expect(page).to have_content('Canada Customs / RIV Form 1 Import Clearance')
    expect(page).to have_content('Pending Requirements')
  end

  scenario 'browse the 50 US states and Canada ruleset directory' do
    login_as(admin, scope: :user)
    visit rules_title_transfers_path

    expect(page).to have_content('50 US States & Canada ruleset')
    expect(page).to have_content('California')
    expect(page).to have_content('Ontario')
    expect(page).to have_content('British Columbia')
  end
end
