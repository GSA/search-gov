# frozen_string_literal: true

# SRCH-6867: one-time strip of legacy SERP keys from affiliates.live_fields_json.
# Deploy gate: post read-only prod counts per dead key on the ticket before running in prod.
class StripDeadLiveFieldsJsonKeys < ActiveRecord::Migration[7.1]
  DEAD_KEYS = %w[
    logo_alt_text
    header_tagline
    header_tagline_url
    managed_header_links
    managed_footer_links
    page_one_more_results_pointer
    no_results_pointer
    footer_fragment
    navigation_dropdown_label
  ].freeze

  def up
    say_with_time 'Stripping dead live_fields_json keys from affiliates' do
      stripped = 0
      Affiliate.reset_column_information
      Affiliate.find_each do |affiliate|
        next if affiliate.live_fields_json.blank?

        data = JSON.parse(affiliate.live_fields_json)
        next unless data.keys.intersect?(DEAD_KEYS)

        cleaned = data.except(*DEAD_KEYS)
        affiliate.update_column(
          :live_fields_json,
          ActiveSupport::OrderedHash[cleaned.sort].to_json
        )
        stripped += 1
      end
      stripped
    end
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end
end
