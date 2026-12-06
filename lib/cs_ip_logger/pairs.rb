# frozen_string_literal: true

module ::CsIpLogger
  # Erlaubte Kontenpaare (z. B. Geschwister über einen Anschluss)
  module Pairs
    def self.normalize(a, b)
      [a.to_i, b.to_i].minmax
    end

    # Paare zwischen den angegebenen Konten: [[a, b], …]
    def self.among(user_ids)
      ids = user_ids.map(&:to_i).uniq
      return [] if ids.size < 2
      DB.query(<<~SQL, ids: ids).map { |row| [row.user_id_a, row.user_id_b] }
        SELECT user_id_a, user_id_b FROM cs_ip_allowed_pairs
        WHERE user_id_a IN (:ids) AND user_id_b IN (:ids)
      SQL
    end

    # { anderes_konto_id => Paar } für ein Konto
    def self.for_user(user_id)
      DB
        .query(<<~SQL, user_id: user_id.to_i)
          SELECT id, user_id_a, user_id_b, note FROM cs_ip_allowed_pairs
          WHERE user_id_a = :user_id OR user_id_b = :user_id
        SQL
        .to_h { |row| [row.user_id_a == user_id.to_i ? row.user_id_b : row.user_id_a, row] }
    end

    # Alle Paare zwischen den Konten anlegen (bei zwei Konten genau eins)
    def self.add(user_ids, note:, by:)
      ids = user_ids.map(&:to_i).uniq.select(&:positive?)
      created = 0
      ids.combination(2).each do |x, y|
        a, b = normalize(x, y)
        created +=
          DB.exec(<<~SQL, a: a, b: b, note: note.presence, by: by.id, now: Time.zone.now)
            INSERT INTO cs_ip_allowed_pairs
              (user_id_a, user_id_b, note, created_by_id, created_at, updated_at)
            VALUES (:a, :b, :note, :by, :now, :now)
            ON CONFLICT (user_id_a, user_id_b)
            DO UPDATE SET note = COALESCE(EXCLUDED.note, cs_ip_allowed_pairs.note),
                          updated_at = :now
          SQL
      end
      created
    end

    def self.remove(id)
      DB.query_single(<<~SQL, id: id.to_i).first
        DELETE FROM cs_ip_allowed_pairs WHERE id = :id
        RETURNING ARRAY[user_id_a, user_id_b]::text
      SQL
    end

    def self.list
      rows = DB.query(<<~SQL)
        SELECT id, user_id_a, user_id_b, note, created_by_id, created_at
        FROM cs_ip_allowed_pairs
        ORDER BY created_at DESC
        LIMIT 1000
      SQL
      users =
        Queries.load_users(rows.flat_map { |r| [r.user_id_a, r.user_id_b, r.created_by_id] }.compact)
      rows.filter_map do |r|
        next unless users[r.user_id_a] && users[r.user_id_b]
        {
          id: r.id,
          accounts: [users[r.user_id_a], users[r.user_id_b]],
          note: r.note,
          created_by: users[r.created_by_id]&.slice(:id, :username),
          created_at: r.created_at,
        }
      end
    end

    def self.forget_user(user_id)
      DB.exec(<<~SQL, user_id: user_id.to_i)
        DELETE FROM cs_ip_allowed_pairs WHERE user_id_a = :user_id OR user_id_b = :user_id
      SQL
    end
  end

  # Als erledigt markierte Überschneidungen
  module Reviews
    def self.mark(ip_key, user_ids, note:, by:)
      DB.exec(<<~SQL, ip_key: ip_key, user_ids: user_ids.map(&:to_i).uniq.sort, note: note.presence, by: by.id, now: Time.zone.now)
        INSERT INTO cs_ip_reviews (ip_key, user_ids, note, reviewed_by_id, created_at, updated_at)
        VALUES (:ip_key, ARRAY[:user_ids]::int[], :note, :by, :now, :now)
        ON CONFLICT (ip_key)
        DO UPDATE SET user_ids = EXCLUDED.user_ids, note = EXCLUDED.note,
                      reviewed_by_id = EXCLUDED.reviewed_by_id, updated_at = :now
      SQL
    end

    def self.unmark(ip_key)
      DB.exec("DELETE FROM cs_ip_reviews WHERE ip_key = :ip_key", ip_key: ip_key)
    end
  end
end
