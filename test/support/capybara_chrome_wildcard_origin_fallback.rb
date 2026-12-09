# Backport of teamcapybara/capybara#2868 (merged 2026-12-02, unreleased as of capybara 3.40.0).
#
# Chrome 158+ rejects origin "*" in the CDP `Storage.clearDataForOrigin` command, which
# Capybara's ChromeDriver#reset! sends after every test, so every system test errors in
# teardown with "invalid argument: * is not a valid URL".
#
# Why not pin Chrome 157 in CI: local Chrome auto-updates to 158+, so local runs stay broken.
# Why not point the Gemfile at capybara master: it is 84 commits ahead of 3.40.0, pulling in
# unrelated unreleased changes.
#
# Remove this file once a capybara release contains #2868.
unless Capybara::VERSION == "3.40.0"
  raise "#{__FILE__} targets capybara 3.40.0 but #{Capybara::VERSION} is loaded. " \
        "Delete it if this release includes teamcapybara/capybara#2868; otherwise update the version check."
end

module CapybaraChromeWildcardOriginFallback
  # Same as Capybara 3.40.0 ChromeDriver#reset!, except that the origin of the page being reset
  # is read before navigating to about:blank, for the fallback in #clear_browser_data.
  # Kept verbatim with upstream rather than split up, so the diff against capybara stays reviewable.
  def reset! # rubocop:disable Metrics/AbcSize
    # Use instance variable directly so we avoid starting the browser just to reset the session
    return unless @browser

    switch_to_window(window_handles.first)
    window_handles.slice(1..).each { |win| close_window(win) }
    return super if chromedriver_version < 73

    timer = Capybara::Helpers.timer(expire_in: 10)
    begin
      origin = current_origin
      clear_storage unless uniform_storage_clear?
      @browser.navigate.to("about:blank")
      wait_for_empty_page(timer)
    rescue *unhandled_alert_errors
      accept_unhandled_reset_alert
      retry
    end

    clear_browser_data(origin)
  end

  private

    def clear_browser_data(origin)
      execute_cdp("Storage.clearDataForOrigin", origin: "*", storageTypes: storage_types_to_clear)
    rescue Selenium::WebDriver::Error::InvalidArgumentError
      # Chrome 158+ rejects the '*' origin, so clear all cookies and the storage of the page being reset
      execute_cdp("Network.clearBrowserCookies")
      return unless origin && clear_all_storage?

      execute_cdp("Storage.clearDataForOrigin", origin: origin, storageTypes: "local_storage")
    end

    def current_origin
      origin = Addressable::URI.parse(current_url)&.origin
      origin if origin&.start_with?("http")
    end
end

Capybara::Selenium::Driver::ChromeDriver.prepend(CapybaraChromeWildcardOriginFallback)
