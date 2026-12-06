# frozen_string_literal: true

module ::Jobs
  # Löscht Einträge, die älter als die eingestellte Frist sind, und Einträge
  # von Konten, die es nicht mehr gibt.
  class CsIpLoggerCleanup < ::Jobs::Scheduled
    every 1.day

    def execute(_args)
      days = SiteSetting.cs_ip_logger_retention_days.to_i
      DB.exec(<<~SQL, cutoff: days.days.ago)
        DELETE FROM cs_ip_logs WHERE last_seen_at < :cutoff
      SQL
      DB.exec(<<~SQL)
        DELETE FROM cs_ip_logs l
        WHERE NOT EXISTS (SELECT 1 FROM users u WHERE u.id = l.user_id)
      SQL
      # Erledigt-Markierungen für IPs, die nicht mehr im Protokoll stehen
      DB.exec(<<~SQL)
        DELETE FROM cs_ip_reviews r
        WHERE NOT EXISTS (
          SELECT 1 FROM cs_ip_logs l
          WHERE #{::CsIpLogger::Queries.key_text_sql} = r.ip_key
        )
      SQL
      DB.exec(<<~SQL)
        DELETE FROM cs_ip_allowed_pairs p
        WHERE NOT EXISTS (SELECT 1 FROM users u WHERE u.id = p.user_id_a)
           OR NOT EXISTS (SELECT 1 FROM users u WHERE u.id = p.user_id_b)
      SQL
    end
  end
end
