# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'db/seeds.rb' do
  around do |example|
    keys = %w[ADMIN_EMAIL ADMIN_NAME ADMIN_PASSWORD]
    original_env = keys.each_with_object({}) { |k, h| h[k] = ENV[k] }
    begin
      ENV['ADMIN_EMAIL'] ||= 'admin@example.com'
      ENV['ADMIN_NAME'] ||= 'Admin User'
      ENV['ADMIN_PASSWORD'] ||= 'changeme'
      example.run
    ensure
      original_env.each { |k, v| ENV[k] = v }
    end
  end

  it 'seeds available vehicles idempotently with valid 17-character VINs' do
    expect { Rails.application.load_seed }.to change(Vehicle, :count).by(8)
    expect { Rails.application.load_seed }.not_to change(Vehicle, :count)

    expect(Vehicle.active.count).to eq(8)
    expect(Vehicle.pluck(:vin).uniq.size).to eq(8)
    Vehicle.find_each do |vehicle|
      expect(vehicle).to be_valid
      expect(vehicle.vin.length).to eq(17)
      expect(vehicle.asking_price_cents).to be > 0
    end
  end
end
