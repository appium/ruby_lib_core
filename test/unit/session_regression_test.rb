# frozen_string_literal: true

require 'test_helper'
require 'webmock/minitest'
require 'minitest/mock'
require 'tempfile'

class SessionRegressionTest < Minitest::Test
  URL = 'http://127.0.0.1:4723'

  def attach(platform, automation, id = platform)
    Appium::Core::Driver.attach_to(id, url: URL, platform_name: platform, automation_name: automation)
  end

  def stub_command(id, command, body, value = nil)
    stub_request(:post, "#{URL}/session/#{id}/#{command}")
      .with(body: body)
      .to_return(headers: { 'Content-Type' => 'application/json' }, body: { value: value }.to_json)
  end

  def test_platform_methods_are_isolated_in_both_creation_orders
    [%w(Android iOS), %w(iOS Android)].each do |platforms|
      drivers = platforms.to_h { |platform| [platform, attach(platform, platform == 'Android' ? 'UiAutomator2' : 'XCUITest')] }
      android_request = stub_command('Android', 'appium/start_recording_screen', { options: { timeLimit: '180', bitRate: 1234 } })
      ios_request = stub_command('iOS', 'appium/start_recording_screen', { options: { timeLimit: '180', videoType: 'mjpeg', videoQuality: 'high' } })

      drivers['Android'].start_recording_screen(bit_rate: 1234)
      drivers['iOS'].start_recording_screen(video_quality: 'high')

      assert_requested android_request
      assert_requested ios_request
      WebMock.reset!
    end
  end

  def test_cores_keep_their_extensions_when_started_later
    android = Appium::Core.for(capabilities: { platformName: 'Android', automationName: 'UiAutomator2' })
    Appium::Core.for(capabilities: { platformName: 'iOS', automationName: 'XCUITest' })
    stub_request(:post, "#{URL}/session")
      .to_return(headers: { 'Content-Type' => 'application/json' },
                 body: { value: { sessionId: 'android', capabilities: {} } }.to_json)
    request = stub_command('android', 'appium/start_recording_screen', { options: { timeLimit: '180', bitRate: 1234 } })

    android.start_driver.start_recording_screen(bit_rate: 1234)

    assert_requested request
  end

  def test_idempotency_key_is_removed_when_starting_a_session_fails
    [
      ->(request) { request.to_raise(Errno::ECONNREFUSED) },
      lambda(&:to_timeout),
      lambda do |request|
        request.to_return(status: 500, headers: { 'Content-Type' => 'application/json' },
                          body: { value: { error: 'session not created', message: 'error', stacktrace: '' } }.to_json)
      end
    ].each do |failure|
      failure.call(stub_request(:post, "#{URL}/session"))
      core = Appium::Core.for(capabilities: { platformName: 'Android', automationName: 'UiAutomator2' })
      assert_raises(StandardError) { core.start_driver }
      assert_requested(:post, "#{URL}/session", times: 1) { |request| request.headers.key?('X-Idempotency-Key') }

      stub_command('Android', 'appium/device/activate_app', { bundleId: 'io.appium' })
      attach('Android', 'UiAutomator2').activate_app('io.appium')

      assert_requested(:post, "#{URL}/session/Android/appium/device/activate_app", times: 1) do |request|
        !request.headers.key?('X-Idempotency-Key')
      end
      WebMock.reset!
    end
  end

  def test_windows_and_mac_recording_options_remain_isolated
    windows = attach('Windows', 'Windows')
    mac = attach('mac', 'mac2')
    attach('iOS', 'XCUITest')
    windows_request = stub_command('Windows', 'appium/start_recording_screen', { options: { audioInput: 'microphone' } })
    mac_request = stub_command('mac', 'appium/start_recording_screen', { options: { deviceId: 1 } })

    windows.start_recording_screen(audio_input: 'microphone')
    mac.start_recording_screen(device_id: 1)

    assert_requested windows_request
    assert_requested mac_request
  end

  def test_wincore_uiautomation_locator_in_driver_and_element_searches
    driver = attach('Windows', 'Wincore')
    condition = "new PropertyCondition(AutomationElement.NameProperty, 'Settings')"
    body = { using: '-windows uiautomation', value: condition }
    element = { Appium::Core::Element::ELEMENT_KEY => 'settings' }
    stub_command('Windows', 'element', body, element)
    stub_command('Windows', 'element/settings/elements', body, [])

    settings = driver.find_element(:windows_uiautomation, condition)

    assert_empty settings.find_elements(:windows_uiautomation, condition)
  end

  def test_custom_finders_in_driver_and_element_searches
    context = Selenium::WebDriver::SearchContext
    original = context.extra_finders
    driver = attach('Android', 'UiAutomator2')
    Appium::Core.register_finder(:widget, '-vendor widget')
    Appium::Core.register_finder(:widget, '-vendor widget')
    Appium::Core.register_finder(:part, '-vendor part')

    stub_command('Android', 'element', { using: '-vendor widget', value: 'Save' },
                 { Appium::Core::Element::ELEMENT_KEY => 'save' })
    stub_command('Android', 'element/save/elements', { using: '-vendor part', value: 'label' }, [])

    assert_raises(ArgumentError) { Appium::Core.register_finder(:widget, '-other widget') }
    assert_raises(ArgumentError) { Appium::Core.register_finder(:xpath, '-vendor xpath') }
    assert_raises(ArgumentError) { Appium::Core.register_finder(:accessibility_id, '-vendor id') }
    assert_empty driver.find_element(widget: 'Save').find_elements(:part, 'label')
  ensure
    context.extra_finders = original
  end

  def test_register_finder_preserves_existing_finders
    context = Selenium::WebDriver::SearchContext
    original = context.extra_finders
    context.extra_finders = original.merge(vendor_id: '-vendor id')
    driver = attach('Android', 'UiAutomator2')

    Appium::Core.register_finder(:widget, '-vendor widget')
    Appium::Core.register_finder(:accessibility_id, 'accessibility id')
    Appium::Core.register_finder(:xpath, 'xpath')

    stub_command('Android', 'elements', { using: 'accessibility id', value: 'Save' }, [])
    stub_command('Android', 'elements', { using: 'xpath', value: '//button' }, [])
    stub_command('Android', 'elements', { using: '-vendor id', value: 'save' }, [])

    assert_empty driver.find_elements(accessibility_id: 'Save')
    assert_empty driver.find_elements(xpath: '//button')
    assert_empty driver.find_elements(vendor_id: 'save')
  ensure
    context.extra_finders = original
  end

  def test_wincore_recording_commands
    driver = attach('Windows', 'WinCore')
    start = stub_command('Windows', 'execute/sync',
                         { script: 'windows: startRecordingScreen', args: [{ videoFps: 30, forceRestart: false }] })
    upload_url = 'https://example.com/video.mp4'
    stub_command('Windows', 'execute/sync',
                 { script: 'windows: stopRecordingScreen', args: [{ remotePath: upload_url, method: 'POST' }] }, '')

    driver.start_recording_screen(fps: 30, force_restart: false)
    assert_requested start
    assert_equal '', driver.stop_recording_screen(remote_path: upload_url, method: 'POST')
  end

  def test_wincore_saves_recording_to_file
    driver = attach('Windows', 'Wincore')
    stub_command('Windows', 'execute/sync', { script: 'windows: stopRecordingScreen', args: [{}] }, 'AP8=')

    Tempfile.create('recording') do |file|
      driver.stop_and_save_recording_screen(file.path)
      assert_equal "\x00\xff".b, File.binread(file.path)
    end
  end

  def test_battery_states_remain_platform_specific
    android = attach('Android', 'UiAutomator2')
    ios = attach('iOS', 'XCUITest')
    %w(Android iOS).each do |id|
      stub_command(id, 'execute/sync', { script: 'mobile: batteryInfo', args: [{}] }, { state: 3, level: 0.5 })
    end

    assert_equal :discharging, android.battery_info[:state]
    assert_equal :full, ios.battery_info[:state]
  end

  def test_relative_app_paths_preserve_capability_keys
    [:app, 'app', :'appium:app', 'appium:app'].each do |key|
      core = Appium::Core.for(capabilities: { key => 'README.md' })

      assert_equal File.expand_path('README.md'), core.caps[key]
      assert_equal({ key.to_s => File.expand_path('README.md') }, core.caps.as_json)
    end
  end

  def test_empty_missing_and_remote_app_paths_are_unchanged
    ['', 'missing.apk', 'https://example.com/app.apk'].each do |app|
      assert_equal app, Appium::Core.for(capabilities: { app: app }).caps[:app]
    end
    assert_empty Appium::Core.for(capabilities: {}).caps.as_json
  end

  def test_context_is_restored_on_exception
    driver = attach('Android', 'UiAutomator2')
    stub_request(:get, "#{URL}/session/Android/context")
      .to_return(headers: { 'Content-Type' => 'application/json' }, body: { value: 'NATIVE_APP' }.to_json)
    stub_command('Android', 'context', { name: 'WEBVIEW' })
    restore = stub_command('Android', 'context', { name: 'NATIVE_APP' })

    error = assert_raises(RuntimeError) do
      driver.within_context('WEBVIEW') { raise 'original failure' }
    end

    assert_equal 'original failure', error.message
    assert_requested restore, times: 1
  end

  def test_attached_driver_wait_defaults
    driver = attach('Android', 'UiAutomator2')

    assert_equal(:ready, driver.wait { :ready })
    assert(driver.wait_true { true })
    assert_raises(Appium::Core::Wait::TimeoutError) do
      driver.wait_true(timeout: 0.001, interval: 0.001) { false }
    end
  end

  def test_unresolvable_direct_connect_host
    connection = Appium::Core::DirectConnections.new('directConnectProtocol' => 'http', 'directConnectHost' => 'absent.invalid',
                                                     'directConnectPort' => 4723, 'directConnectPath' => '/')
    Socket.stub(:getaddrinfo, ->(*) { raise SocketError }) { refute_predicate connection, :valid? }
  end

  def test_sessions_without_platform_extensions_use_common_webdriver_commands
    [%w(Android Gecko), %w(iOS Safari), %w(mac Safari), %w(mac Gecko), %w(mac Native),
     %w(Windows Gecko), %w(Tizen Tizen), %w(Linux YouiEngine), %w(Linux Mac), %w(Linux Gecko)].each do |platform, automation|
      driver = attach(platform, automation)
      stub_request(:get, "#{URL}/session/#{platform}/title")
        .to_return(headers: { 'Content-Type' => 'application/json' }, body: { value: 'Home' }.to_json)
      assert_equal 'Home', driver.title
    end
  end

  def test_background_app_requires_a_platform_implementation
    assert_raises(NotImplementedError) { attach('mac', 'Safari').background_app }
  end

  def test_incomplete_direct_connect_url_preserves_server_url
    client = Appium::Core::Base::Http::Default.new
    original = client.update_sending_request_to(scheme: 'http', host: 'localhost', port: 4723, path: '/')
    target = { scheme: 'https', host: 'example.org', port: 443, path: '/wd/hub' }

    target.each_key do |missing|
      incomplete = target.merge(missing => nil)
      assert_equal original, client.update_sending_request_to(**incomplete)
      assert_equal original, client.send(:server_url)
    end
  end

  def test_direct_connect_ipv6_with_and_without_brackets
    ['2001:db8::1', '[2001:db8::1]'].each do |host|
      client = Appium::Core::Base::Http::Default.new
      client.update_sending_request_to(scheme: 'http', host: host, port: 4723, path: 'wd/hub')

      assert_equal 'http://[2001:db8::1]:4723/wd/hub/', client.send(:server_url).to_s
    end
  end
end
