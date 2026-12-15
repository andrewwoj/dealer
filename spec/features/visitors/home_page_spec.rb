# Feature: Home page
#   As a visitor
#   I want to visit a home page
#   So I can learn more about the website
RSpec.feature 'Home page' do
  # Scenario: Visit the home page
  #   Given I am a visitor
  #   When I visit the home page
  #   Then I see "Welcome"
  scenario 'visit the home page' do
    visit root_path
    expect(page).to have_content 'Home'
    expect(page).to have_content 'Inventory'
    expect(page).to have_content 'Contact Us'
    expect(page).to have_content 'About'
  end

  scenario 'browse inventory cards and open a vehicle' do
    vehicle = FactoryGirl.create(:vehicle, year: 2025, make: 'Lucid', model: 'Air')

    visit root_path
    expect(page).to have_title 'Vehicle Inventory | Lucid Motors'
    expect(page).to have_selector 'header img[alt="Lucid Motors"]'
    within('.vehicle-card') do
      expect(page).to have_content vehicle.vin
      click_link 'View details'
    end

    expect(page).to have_current_path vehicle_path(vehicle)
    expect(page).to have_selector 'h1', text: '2025 Lucid Air'
  end
end
