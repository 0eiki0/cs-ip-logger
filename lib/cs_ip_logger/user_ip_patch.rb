# frozen_string_literal: true

module ::CsIpLogger
  module UserIpPatch
    def update_ip_address!(user_id, new_ip:, old_ip:)
      CsIpLogger::Recorder.record(user_id, new_ip)
      super
    end
  end
end
