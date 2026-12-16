# frozen_string_literal: true

# Default database seed records loaded via `rake db:seed` (or `rake db:setup`).
# Environment variables (ENV['...']) can be set in the .env file.

user = CreateAdminService.new.call
puts "CREATED ADMIN USER: #{user.email}"

new_mso_comment = 'New inventory. Manufacturer Statement of Origin (MSO) ' \
                  'on file; ready for initial title issuance and registration.'

vehicles = [
  {
    vin: '50EA1GAA7TA041821',
    year: 2026,
    make: 'Lucid',
    model: 'Air',
    trim: 'Pure',
    mileage: 14,
    exterior_color: 'Stellar White',
    interior_color: 'Mojave PurLuxe',
    transmission: 'Single-Speed Direct Drive',
    body_style: 'Sedan',
    drivetrain: 'RWD',
    engine: 'Single-Motor Electric (430 hp)',
    options: 'DreamDrive, Surreal Sound, 19" Aero Range Wheels, ' \
             'Comfort & Convenience Package',
    comments: new_mso_comment,
    asking_price_cents: 6_990_000,
    active: true
  },
  {
    vin: '50EA1GBAXTA042105',
    year: 2026,
    make: 'Lucid',
    model: 'Air',
    trim: 'Touring',
    mileage: 19,
    exterior_color: 'Infinite Black',
    interior_color: 'Santa Cruz Leather',
    transmission: 'Single-Speed Direct Drive',
    body_style: 'Sedan',
    drivetrain: 'AWD',
    engine: 'Dual-Motor Electric (620 hp)',
    options: 'Glass Canopy, DreamDrive Pro, Surreal Sound Pro, ' \
             '20" Aero Lite Wheels, Stealth Appearance',
    comments: new_mso_comment,
    asking_price_cents: 7_890_000,
    active: true
  },
  {
    vin: '50EA1GCA1TA042489',
    year: 2026,
    make: 'Lucid',
    model: 'Air',
    trim: 'Grand Touring',
    mileage: 22,
    exterior_color: 'Cosmos Silver',
    interior_color: 'Tahoe Leather',
    transmission: 'Single-Speed Direct Drive',
    body_style: 'Sedan',
    drivetrain: 'AWD',
    engine: 'Dual-Motor Electric (819 hp)',
    options: 'Glass Canopy, DreamDrive Pro, Surreal Sound Pro, ' \
             '20-Way Heated & Ventilated Massage Seats, 21" Aero Blade Wheels',
    comments: new_mso_comment,
    asking_price_cents: 11_090_000,
    active: true
  },
  {
    vin: '50EG1GCA6TA003214',
    year: 2026,
    make: 'Lucid',
    model: 'Gravity',
    trim: 'Grand Touring',
    mileage: 16,
    exterior_color: 'Aurora Green',
    interior_color: 'Yosemite PurLuxe',
    transmission: 'Single-Speed Direct Drive',
    body_style: 'SUV',
    drivetrain: 'AWD',
    engine: 'Dual-Motor Electric (828 hp)',
    options: 'Three-Row Seating, Dynamic Handling Package, DreamDrive Pro, ' \
             'Surreal Sound Pro, 22" Sport Wheels, Towing Package',
    comments: new_mso_comment,
    asking_price_cents: 9_490_000,
    active: true
  },
  {
    vin: '50EA1GSA3SA031042',
    year: 2025,
    make: 'Lucid',
    model: 'Air',
    trim: 'Sapphire',
    mileage: 1_240,
    exterior_color: 'Sapphire Blue',
    interior_color: 'Sapphire Mojave',
    transmission: 'Single-Speed Direct Drive',
    body_style: 'Sedan',
    drivetrain: 'Tri-Motor AWD',
    engine: 'Tri-Motor Electric (1,234 hp)',
    options: 'Carbon Ceramic Brakes, Track-Tuned Suspension, ' \
             '20"/21" Aero Sapphire Wheels, DreamDrive Pro, Surreal Sound Pro',
    comments: 'Executive demo. Clean Arizona dealer title in hand, ' \
              'lien-free, odometer disclosure verified; ready for title ' \
              'transfer.',
    asking_price_cents: 24_900_000,
    active: true
  },
  {
    vin: '50EA1GCA0SA029876',
    year: 2025,
    make: 'Lucid',
    model: 'Air',
    trim: 'Grand Touring',
    mileage: 6_480,
    exterior_color: 'Zenith Red',
    interior_color: 'Mojave Leather',
    transmission: 'Single-Speed Direct Drive',
    body_style: 'Sedan',
    drivetrain: 'AWD',
    engine: 'Dual-Motor Electric (819 hp)',
    options: 'Glass Canopy, DreamDrive Pro, Surreal Sound Pro, ' \
             'Comfort & Convenience Package, 21" Aero Blade Wheels',
    comments: 'Certified Pre-Owned. Clean single-owner California title in ' \
              'hand, lien release on file, odometer disclosure verified.',
    asking_price_cents: 9_250_000,
    active: true
  },
  {
    vin: '50EA1GBA0RA018453',
    year: 2024,
    make: 'Lucid',
    model: 'Air',
    trim: 'Touring',
    mileage: 14_320,
    exterior_color: 'Fathom Blue',
    interior_color: 'Santa Cruz Leather',
    transmission: 'Single-Speed Direct Drive',
    body_style: 'Sedan',
    drivetrain: 'AWD',
    engine: 'Dual-Motor Electric (620 hp)',
    options: 'Metal Roof, DreamDrive Premium, Surreal Sound, ' \
             '20" Aero Lite Wheels, Heated Steering Wheel',
    comments: 'Certified Pre-Owned. Clean single-owner Texas title in hand, ' \
              'lien-free, odometer disclosure verified; ready for title ' \
              'transfer.',
    asking_price_cents: 6_490_000,
    active: true
  },
  {
    vin: '50EA1GAA5PA009617',
    year: 2023,
    make: 'Lucid',
    model: 'Air',
    trim: 'Pure',
    mileage: 22_850,
    exterior_color: 'Quantum Grey',
    interior_color: 'Mojave PurLuxe',
    transmission: 'Single-Speed Direct Drive',
    body_style: 'Sedan',
    drivetrain: 'AWD',
    engine: 'Dual-Motor Electric (480 hp)',
    options: 'DreamDrive, Surreal Sound, 19" Aero Range Wheels, ' \
             'Comfort & Convenience Package',
    comments: 'Pre-Owned. Clean Florida title in hand, lien release ' \
              'verified, odometer disclosure on file; ready for title ' \
              'transfer.',
    asking_price_cents: 5_190_000,
    active: true
  }
]

vehicles.each do |attrs|
  vehicle = Vehicle.find_or_create_by!(vin: attrs[:vin]) do |v|
    v.assign_attributes(attrs)
  end
  label = "#{vehicle.year} #{vehicle.make} #{vehicle.model} #{vehicle.trim}"
  puts "SEEDED VEHICLE: #{label} (#{vehicle.vin})"
end
