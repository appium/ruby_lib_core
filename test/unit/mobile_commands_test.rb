# frozen_string_literal: true

require 'test_helper'
require 'webmock/minitest'
require 'tmpdir'

class MobileCommandsTest < Minitest::Test
  include AppiumLibCoreTest::Mock

  def attach(platform, automation)
    Appium::Core::Driver.attach_to('1234567890', url: NOSESSION, platform_name: platform, automation_name: automation)
  end

  def mobile_command(script, options, result = nil)
    stub_request(:post, "#{SESSION}/execute/sync")
      .with(body: { script: script, args: [options] })
      .to_return(headers: HEADER, body: { value: result }.to_json)
  end

  def test_mobile_clipboard_encodes_and_decodes_image_bytes
    bytes = "\x00\xff".b
    [%w(Android UiAutomator2), %w(iOS XCUITest)].each do |platform, automation|
      driver = attach(platform, automation)
      write = mobile_command('mobile:setClipboard', { contentType: 'image', content: 'AP8=' })
      mobile_command('mobile:getClipboard', { contentType: 'image' }, 'AP8=')

      driver.set_clipboard(content: bytes, content_type: :image)
      assert_requested write, times: 1
      assert_equal bytes, driver.get_clipboard(content_type: :image)
      assert_raises(Appium::Core::Error::ArgumentError) { driver.get_clipboard(content_type: :unknown) }
      assert_raises(Appium::Core::Error::ArgumentError) { driver.set_clipboard(content: bytes, content_type: :unknown) }
      WebMock.reset!
    end
  end

  def test_android_clipboard_label
    driver = attach('Android', 'UiAutomator2')
    write = mobile_command('mobile:setClipboard', { contentType: 'plaintext', content: 'YQ==', label: 'Title' })
    driver.set_clipboard(content: 'a', label: 'Title')
    assert_requested write
  end

  def test_unknown_battery_state_preserves_level
    mobile_command('mobile: batteryInfo', {}, { state: 99, level: 0.5 })
    [%w(Android UiAutomator2), %w(iOS XCUITest)].each do |platform, automation|
      assert_equal({ state: :unknown, level: 0.5 }, attach(platform, automation).battery_info)
    end
  end

  def test_xcuitest_performance_recording
    driver = attach('iOS', 'XCUITest')
    start = mobile_command('mobile: startPerfRecord', { timeout: 1000, profileName: 'Time Profiler', pid: 42 })
    mobile_command('mobile: stopPerfRecord', { profileName: 'Time Profiler' }, 'AP8=')

    driver.start_performance_record(timeout: 1000, profile_name: 'Time Profiler', pid: 42)
    assert_requested start
    Dir.mktmpdir do |dir|
      path = File.join(dir, 'trace')
      driver.get_performance_record(save_file_path: path, profile_name: 'Time Profiler')
      assert_equal "\x00\xff".b, File.binread("#{path}.zip")
    end
  end

  def test_xcuitest_hide_keyboard_with_and_without_key
    driver = attach('iOS', 'XCUITest')
    default = mobile_command('mobile:hideKeyboard', {})
    # The XCUITest driver reads the close keys from 'keys' and drops any other argument.
    custom = mobile_command('mobile:hideKeyboard', { keys: ['Return'] })
    driver.hide_keyboard
    driver.hide_keyboard('Return')
    assert_requested default
    assert_requested custom
  end

  def test_default_keyboard_close_key
    driver = attach('mac', 'Safari')
    request = mobile_command('mobile:hideKeyboard', { key: 'Done' })
    driver.hide_keyboard
    assert_requested request
  end

  def test_android_system_bars
    bars = { 'statusBar' => { 'visible' => true, 'height' => 24 } }
    mobile_command('mobile:getSystemBars', {}, bars)
    assert_equal bars, attach('Android', 'UiAutomator2').system_bars
  end

  def test_invalid_emulator_network_settings
    driver = attach('Android', 'UiAutomator2')
    assert_raises(Appium::Core::Error::ArgumentError) { driver.gsm_signal(:invalid) }
    assert_raises(Appium::Core::Error::ArgumentError) { driver.set_network_speed(:invalid) }
  end

  def test_unrecognized_app_state_is_returned_to_caller
    mobile_command('mobile:queryAppState', { appId: 'my.app', bundleId: 'my.app' }, 99)
    assert_equal 99, attach('Android', 'UiAutomator2').app_state('my.app')
  end

  def test_recording_upload_options
    driver = attach('Android', 'UiAutomator2')
    request = stub_request(:post, "#{SESSION}/appium/start_recording_screen")
              .with(body: { options: { timeLimit: '180', forceRestart: false } })
              .to_return(headers: HEADER, body: { value: nil }.to_json)
    driver.start_recording_screen(force_restart: false)
    assert_requested request
    assert_raises(Appium::Core::Error::ArgumentError) { driver.start_recording_screen(force_restart: 'false') }
    assert_raises(Appium::Core::Error::ArgumentError) { driver.stop_recording_screen(remote_path: 'https://example.org/video', method: 'GET') }
  end
end
