module Spree
  module ActiveShipping
    # UPS charges every box as a parcel of its own, so units share boxes instead of shipping one per box.
    # A product with its own product packages keeps shipping in those.
    module UpsPacking
      # A box past any of these pays an Additional Handling surcharge, which can cost more than a second box.
      # UPS revises them: https://www.ups.com/us/en/support/shipping-support/shipping-dimensions-weight
      MAX_WEIGHT = 800 # ounces (50 lbs)
      MAX_LENGTH = 48 # inches
      MAX_SECOND_SIDE = 30 # inches
      MAX_LENGTH_PLUS_GIRTH = 105 # inches
      MAX_VOLUME = 10_368 # cubic inches

      CUBIC_INCHES_PER_POUND = 139

      private

      def convert_package_to_item_packages_array(package)
        boxed, loose = package.contents.partition { |item| item.variant.product.product_packages.any? }.map do |contents|
          contents.empty? ? [] : super(Spree::Stock::Package.new(package.stock_location, contents))
        end

        max_weight = [get_max_weight(package), MAX_WEIGHT].select(&:positive?).min
        boxed + stack_units(loose, max_weight)
      end

      # shortcut: one pile per box, flat side down, so a box can close with room left beside the pile; use real bin
      # packing if stores need tighter quotes.
      def stack_units(units, max_weight)
        units.each_with_object([]) do |(weight, *dimensions), boxes|
          height, width, length = dimensions.map(&:to_d).sort
          next if length.zero? # no dimensions: UPS cannot rate it

          unit = [weight, length, width, height]
          box = boxes.last
          stacked = box && [box[0] + weight, [box[1], length].max, [box[2], width].max, box[3] + height]

          if stacked && avoids_surcharges?(stacked, max_weight) &&
              billable_pounds(stacked) <= billable_pounds(box) + billable_pounds(unit)
            boxes[-1] = stacked
          else
            boxes << unit
          end
        end
      end

      def avoids_surcharges?((weight, *dimensions), max_weight)
        shortest, second, longest = dimensions.sort

        weight <= max_weight && longest <= MAX_LENGTH && second <= MAX_SECOND_SIDE &&
          longest + 2 * (second + shortest) <= MAX_LENGTH_PLUS_GIRTH && dimensions.inject(:*) <= MAX_VOLUME
      end

      # UPS bills whichever is greater, the weight or the space the box takes, rounded up to a pound.
      def billable_pounds((weight, *dimensions))
        [weight / 16, dimensions.inject(:*) / CUBIC_INCHES_PER_POUND].max.ceil
      end
    end
  end
end
