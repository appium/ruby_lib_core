# frozen_string_literal: true

# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

require 'test_helper'
require 'webmock/minitest'
require 'tmpdir'

# $ rake test:unit TEST=test/unit/common/element_test.rb
class AppiumLibCoreTest
  class ElementTest < Minitest::Test
    include AppiumLibCoreTest::Mock

    def setup
      @core ||= ::Appium::Core.for(Caps.android)
      @driver ||= android_mock_create_session_w3c
    end

    def test_save_element_screenshot_writes_decoded_bytes_even_with_another_extension
      stub_request(:get, "#{SESSION}/element/id/screenshot")
        .to_return(headers: HEADER, body: { value: 'AP8=' }.to_json)
      element = ::Appium::Core::Element.new(@driver.bridge, 'id')

      Dir.mktmpdir do |dir|
        path = File.join(dir, 'screenshot.bin')
        element.save_screenshot(path)
        assert_equal "\x00\xff".b, File.binread(path)
      end
      assert_raises(::Appium::Core::Error::UnsupportedOperationError) { element.screenshot_as(:jpeg) }
    end

    def test_method_missing
      stub_request(:get, "#{SESSION}/element/id/attribute/content-desc")
        .to_return(headers: HEADER, status: 200, body: { value: '' }.to_json)

      e = ::Appium::Core::Element.new(@driver.send(:bridge), 'id')
      e.content_desc

      assert_requested(:get, "#{SESSION}/element/id/attribute/content-desc", times: 1)
    end

    def test_element_screenshot_as
      stub_request(:get, "#{SESSION}/element/id/screenshot")
        .to_return(headers: HEADER, status: 200,
                   body: { value: 'iVBORw0KGgoAAAANSUhEUgAABDgAAAB+CAIAAABOPDa6AAAAAX' }.to_json)

      e = ::Appium::Core::Element.new(@driver.send(:bridge), 'id')
      assert_equal 'iVBORw0KGgoAAAANSUhEUgAABDgAAAB+CAIAAABOPDa6AAAAAX', e.screenshot_as(:base64)
      assert_requested(:get, "#{SESSION}/element/id/screenshot", times: 1)
    end

    def test_element_screenshot
      stub_request(:get, "#{SESSION}/element/id/screenshot")
        .to_return(headers: HEADER, status: 200,
                   body: { value: 'iVBORw0KGgoAAAANSUhEUgAABDgAAAB+CAIAAABOPDa6AAAAAX' }.to_json)

      e = ::Appium::Core::Element.new(@driver.send(:bridge), 'id')
      assert_equal 'iVBORw0KGgoAAAANSUhEUgAABDgAAAB+CAIAAABOPDa6AAAAAX', e.screenshot
      assert_requested(:get, "#{SESSION}/element/id/screenshot", times: 1)
    end
  end
end
