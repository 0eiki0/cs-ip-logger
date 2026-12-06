# frozen_string_literal: true

# Übernimmt die IPs, die Discourse selbst schon kennt (letzte IP,
# Registrierungs-IP und der IP-Verlauf), damit Überschneidungen sofort
# sichtbar sind und nicht erst nach Wochen.
class BackfillCsIpLogs < ActiveRecord::Migration[7.0]
  def up
    execute <<~SQL
      INSERT INTO cs_ip_logs (user_id, ip_address, first_seen_at, last_seen_at)
      SELECT user_id, ip_address, MIN(first_seen_at), MAX(last_seen_at)
      FROM (
        SELECT id AS user_id, ip_address,
               created_at AS first_seen_at,
               COALESCE(last_seen_at, created_at) AS last_seen_at
        FROM users
        WHERE id > 0 AND ip_address IS NOT NULL

        UNION ALL

        SELECT id, registration_ip_address, created_at, created_at
        FROM users
        WHERE id > 0 AND registration_ip_address IS NOT NULL

        UNION ALL

        SELECT user_id, ip_address, created_at, updated_at
        FROM user_ip_address_histories
        WHERE user_id > 0 AND ip_address IS NOT NULL
      ) known
      GROUP BY user_id, ip_address
      ON CONFLICT (user_id, ip_address) DO NOTHING
    SQL
  end

  def down
    # Daten bleiben; die Tabelle entfernt die vorige Migration
  end
end
