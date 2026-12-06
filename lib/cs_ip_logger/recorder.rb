# frozen_string_literal: true

require "ipaddr"

module ::CsIpLogger
  module Recorder
    # Pro Nutzer und IP höchstens alle 5 Minuten in die Datenbank schreiben
    THROTTLE_SECONDS = 300

    def self.record(user_id, ip, force: false)
      return if !SiteSetting.cs_ip_logger_enabled
      return if user_id.blank? || user_id.to_i <= 0 # System und Bots
      ip = normalize(ip)
      return if ip.nil?

      unless force
        key = "cs_ip_logger:#{user_id}:#{ip}"
        return unless Discourse.redis.set(key, "1", ex: THROTTLE_SECONDS, nx: true)
      end

      DB.exec(<<~SQL, user_id: user_id.to_i, ip: ip, now: Time.zone.now)
        INSERT INTO cs_ip_logs (user_id, ip_address, first_seen_at, last_seen_at)
        VALUES (:user_id, :ip::inet, :now, :now)
        ON CONFLICT (user_id, ip_address)
        DO UPDATE SET last_seen_at = :now
      SQL
    rescue => e
      # Das Protokoll darf nie den normalen Betrieb stören
      Rails.logger.warn("[cs-ip-logger] #{e.class}: #{e.message}")
    end

    def self.forget(user_id)
      DB.exec("DELETE FROM cs_ip_logs WHERE user_id = :user_id", user_id: user_id.to_i)
    end

    def self.normalize(ip)
      return nil if ip.blank?
      IPAddr.new(ip.to_s).to_s
    rescue IPAddr::Error
      nil
    end
  end
end
