# frozen_string_literal: true

require "ipaddr"

module ::CsIpLogger
  module Queries
    PAGE_SIZE = 30

    # Vergleichsschlüssel: exakte IP oder – je nach Einstellung – das Netz
    # (IPv4 /24, IPv6 /64), weil sich Anschlüsse oft nur in den letzten
    # Stellen ändern.
    def self.key_sql(column = "l.ip_address")
      if SiteSetting.cs_ip_logger_match_subnet
        "network(set_masklen(#{column}, CASE WHEN family(#{column}) = 4 THEN 24 ELSE 64 END))"
      else
        column
      end
    end

    def self.key_text_sql(column = "l.ip_address")
      if SiteSetting.cs_ip_logger_match_subnet
        "#{key_sql(column)}::text"
      else
        "host(#{column})"
      end
    end

    # Ignorierte IPs/Netze (z. B. Schule, Firma, Mobilfunk-Gateway)
    def self.ignored
      SiteSetting
        .cs_ip_logger_ignored_ips
        .to_s
        .split("|")
        .map(&:strip)
        .filter_map do |entry|
          IPAddr.new(entry)
          entry
        rescue IPAddr::Error
          nil
        end
    end

    def self.ignored_sql(column = "l.ip_address")
      return "" if ignored.empty?
      " AND NOT (#{column} <<= ANY(ARRAY[:ignored]::inet[]))"
    end

    def self.params(extra = {})
      ignored.empty? ? extra : extra.merge(ignored: ignored)
    end

    # IPs/Netze, die von mehr als einem Konto genutzt wurden.
    # status "open": noch nicht erledigt (oder seitdem ein neues Konto dazu)
    # status "done": als erledigt markiert
    # Gruppen, in denen jedes Kontenpaar als Ausnahme eingetragen ist,
    # erscheinen in keiner der beiden Listen.
    def self.overlaps(offset: 0, status: "open")
      offset = [offset.to_i, 0].max
      done = status.to_s == "done"
      status_sql =
        if done
          "r.id IS NOT NULL AND g.user_ids <@ r.user_ids"
        else
          "(r.id IS NULL OR NOT (g.user_ids <@ r.user_ids))"
        end
      order_sql = done ? "r.updated_at DESC" : "g.last_seen_at DESC"

      rows = DB.query(<<~SQL, **params(limit: PAGE_SIZE, offset: offset))
        WITH logs AS (
          SELECT l.user_id, l.ip_address, l.first_seen_at, l.last_seen_at,
                 #{key_sql} AS ip_key, #{key_text_sql} AS ip_text
          FROM cs_ip_logs l
          WHERE l.user_id > 0#{ignored_sql}
        ),
        groups AS (
          SELECT ip_key, MIN(ip_text) AS ip_text,
                 ARRAY_AGG(DISTINCT user_id ORDER BY user_id) AS user_ids,
                 COUNT(DISTINCT user_id) AS user_count,
                 MAX(last_seen_at) AS last_seen_at
          FROM logs
          GROUP BY ip_key
          HAVING COUNT(DISTINCT user_id) > 1
        ),
        picked AS (
          SELECT g.ip_key, g.ip_text, g.user_ids, g.user_count, g.last_seen_at,
                 r.id AS review_id, r.updated_at AS reviewed_at,
                 r.reviewed_by_id, r.note AS review_note
          FROM groups g
          LEFT JOIN cs_ip_reviews r ON r.ip_key = g.ip_text
          WHERE #{status_sql}
            AND EXISTS (
              SELECT 1
              FROM unnest(g.user_ids) a(id)
              JOIN unnest(g.user_ids) b(id) ON a.id < b.id
              WHERE NOT EXISTS (
                SELECT 1 FROM cs_ip_allowed_pairs p
                WHERE p.user_id_a = a.id AND p.user_id_b = b.id
              )
            )
          ORDER BY #{order_sql}
          LIMIT :limit OFFSET :offset
        )
        SELECT p.ip_text, p.user_count, p.last_seen_at AS group_last_seen_at,
               p.review_id, p.reviewed_at, p.reviewed_by_id, p.review_note,
               l.user_id, host(l.ip_address) AS ip,
               l.first_seen_at, l.last_seen_at
        FROM picked p
        JOIN logs l ON l.ip_key = p.ip_key
        ORDER BY #{order_sql.sub("r.updated_at", "p.reviewed_at").sub("g.", "p.")},
                 p.ip_text, l.last_seen_at DESC
      SQL

      users = load_users(rows.map(&:user_id) + rows.map(&:reviewed_by_id).compact)
      groups =
        rows
          .group_by(&:ip_text)
          .map do |ip_text, entries|
            first = entries.first
            accounts =
              entries
                .group_by(&:user_id)
                .filter_map do |user_id, list|
                  next unless users[user_id]
                  users[user_id].merge(
                    ips: list.map(&:ip).uniq,
                    first_seen_at: list.map(&:first_seen_at).min,
                    last_seen_at: list.map(&:last_seen_at).max,
                  )
                end
            {
              ip: ip_text,
              user_count: first.user_count,
              user_ids: entries.map(&:user_id).uniq.sort,
              last_seen_at: first.group_last_seen_at,
              reviewed: done,
              # Schon einmal erledigt, aber inzwischen ein neues Konto dazu
              reopened: !done && first.review_id.present?,
              reviewed_at: first.reviewed_at,
              reviewed_by: users[first.reviewed_by_id]&.slice(:id, :username),
              review_note: first.review_note,
              allowed_pairs: Pairs.among(entries.map(&:user_id).uniq),
              accounts: accounts,
            }
          end

      { groups: groups, offset: offset, status: done ? "done" : "open", has_more: groups.size == PAGE_SIZE }
    end

    # Alle IPs eines Kontos und die Konten, mit denen es IPs teilt
    def self.for_user(user)
      ips = DB.query(<<~SQL, user_id: user.id)
        SELECT host(l.ip_address) AS ip, #{key_text_sql} AS ip_text,
               l.first_seen_at, l.last_seen_at
        FROM cs_ip_logs l
        WHERE l.user_id = :user_id
        ORDER BY l.last_seen_at DESC
      SQL

      shared = DB.query(<<~SQL, **params(user_id: user.id))
        WITH mine AS (
          SELECT DISTINCT #{key_sql} AS ip_key
          FROM cs_ip_logs l
          WHERE l.user_id = :user_id#{ignored_sql}
        )
        SELECT l.user_id, #{key_text_sql} AS ip_text,
               MIN(l.first_seen_at) AS first_seen_at,
               MAX(l.last_seen_at) AS last_seen_at
        FROM cs_ip_logs l
        JOIN mine m ON m.ip_key = #{key_sql}
        WHERE l.user_id <> :user_id AND l.user_id > 0
        GROUP BY l.user_id, ip_text
      SQL

      users = load_users(shared.map(&:user_id))
      by_ip = shared.group_by(&:ip_text)
      ignored_list = ignored
      allowed = Pairs.for_user(user.id)

      linked =
        shared
          .group_by(&:user_id)
          .filter_map do |user_id, list|
            next unless users[user_id]
            pair = allowed[user_id]
            users[user_id].merge(
              shared_ips: list.map(&:ip_text).uniq,
              last_seen_at: list.map(&:last_seen_at).max,
              allowed_pair_id: pair&.id,
              allowed_note: pair&.note,
            )
          end
          .sort_by do |u|
            [u[:allowed_pair_id] ? 1 : 0, -u[:shared_ips].size, -(u[:last_seen_at]&.to_i || 0)]
          end

      {
        user: load_users([user.id])[user.id],
        ips:
          ips.map do |row|
            {
              ip: row.ip,
              ip_key: row.ip_text,
              first_seen_at: row.first_seen_at,
              last_seen_at: row.last_seen_at,
              ignored: ignored?(row.ip, ignored_list),
              shared_with:
                (by_ip[row.ip_text] || [])
                  .map(&:user_id)
                  .uniq
                  .count { |id| users[id] && !allowed[id] },
            }
          end,
        linked_accounts: linked,
      }
    end

    # Alle Konten, die eine IP bzw. ein Netz (CIDR) genutzt haben
    def self.for_ip(query)
      rows = DB.query(<<~SQL, ip: query)
        SELECT l.user_id, host(l.ip_address) AS ip, l.first_seen_at, l.last_seen_at
        FROM cs_ip_logs l
        WHERE l.ip_address <<= :ip::inet AND l.user_id > 0
        ORDER BY l.last_seen_at DESC
        LIMIT 500
      SQL

      users = load_users(rows.map(&:user_id))
      accounts =
        rows
          .group_by(&:user_id)
          .filter_map do |user_id, list|
            next unless users[user_id]
            users[user_id].merge(
              ips: list.map(&:ip).uniq,
              first_seen_at: list.map(&:first_seen_at).min,
              last_seen_at: list.map(&:last_seen_at).max,
            )
          end

      { ip: query, accounts: accounts }
    end

    def self.ignored?(ip, list)
      addr = IPAddr.new(ip)
      list.any? { |entry| IPAddr.new(entry).include?(addr) }
    rescue IPAddr::Error
      false
    end

    def self.load_users(ids)
      ids = ids.uniq
      return {} if ids.empty?

      User
        .where(id: ids)
        .to_h do |u|
          [
            u.id,
            {
              id: u.id,
              username: u.username,
              name: u.name,
              avatar_template: u.avatar_template,
              admin: u.admin,
              moderator: u.moderator,
              suspended: u.suspended?,
              silenced: u.silenced?,
              created_at: u.created_at,
              user_last_seen_at: u.last_seen_at,
            },
          ]
        end
    end
  end
end
