module Vehicles
  class Delete
    attr_reader :vehicle

    def initialize(vehicle)
      @vehicle = vehicle
    end

    def call
      if vehicle.title_transfers.exists?
        raise ActiveRecord::RecordNotDestroyed.new('Cannot delete vehicle with title transfers', vehicle)
      end

      vehicle.images.each do |image|
        Images::Delete.new(image).call
      end
      vehicle.destroy!
    end
  end
end
