require_dependency 'spree/calculator'

module Spree
  module Calculator::Shipping
    module UpsRest
      class Base < Spree::Calculator::Shipping::ActiveShipping::Base
        include ::Spree::ActiveShipping::UpsPacking

        def carrier
          config = Spree::ActiveShipping::Config
          access_token = config[:ups_access_token].presence

          options = {
            client_id: config[:ups_client_id].presence || ENV['STORE_UPS_CLIENT_ID'],
            client_secret: config[:ups_client_secret].presence || ENV['STORE_UPS_CLIENT_SECRET'],
            access_token: access_token,
            refresh_token: config[:ups_refresh_token],
            test: config[:test_mode]
          }
          # A store that has not connected its own UPS account quotes with Spillover's, as USPS and FedEx do.
          options[:origin_account] = ENV['UPS_SPILLOVER_ACCOUNT_NUMBER'] unless access_token

          ::ActiveShipping::UPSRest.new(**options)
        end

        protected
        # weight limit in ounces http://www.ups.com/content/us/en/resources/prepare/oversize.html
        def max_weight_for_country(country)
          2400    # 150 lbs
        end
      end
    end
  end
end
