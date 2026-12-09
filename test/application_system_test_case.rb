require "test_helper"
require "support/system_test_helpers"
require "support/capybara_chrome_wildcard_origin_fallback"

# Some form controls (toggle chips, custom checkboxes) visually hide the
# native <input> and present the <label> as the interactive surface. Clicking
# the label is equivalent to clicking the input, so let Capybara do that
# automatically for check/uncheck/choose.
Capybara.automatic_label_click = true

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  include SystemTestHelpers

  # Default to headless so system tests don't steal focus. Set HEADED=1 locally
  # to see the browser (e.g. for debugging); CI always runs headless.
  headed = ENV["HEADED"] == "1" && ENV["CI"].blank?
  driven_by :selenium, using: (headed ? :chrome : :headless_chrome), screen_size: [1400, 1400]
end
