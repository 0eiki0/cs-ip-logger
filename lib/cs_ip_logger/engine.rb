# frozen_string_literal: true

module ::CsIpLogger
  class Engine < ::Rails::Engine
    engine_name PLUGIN_NAME
    isolate_namespace CsIpLogger
  end
end
