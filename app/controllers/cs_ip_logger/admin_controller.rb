# frozen_string_literal: true

require "ipaddr"

module ::CsIpLogger
  class AdminController < ::Admin::StaffController
    requires_plugin PLUGIN_NAME

    before_action :ensure_can_view

    def overlaps
      render json: Queries.overlaps(offset: params[:offset], status: params[:status])
    end

    # Überschneidung als erledigt markieren
    def review
      ip_key = params.require(:ip).to_s
      user_ids = Array(params.require(:user_ids)).map(&:to_i).select(&:positive?).uniq
      raise Discourse::InvalidParameters.new(:user_ids) if user_ids.size < 2
      Reviews.mark(ip_key, user_ids, note: params[:note].to_s.strip[0, 500], by: current_user)
      log("cs_ip_overlap_reviewed", ip: ip_key, user_ids: user_ids.join(","))
      render json: success_json
    end

    # Erledigt-Markierung zurücknehmen
    def unreview
      ip_key = params.require(:ip).to_s
      Reviews.unmark(ip_key)
      log("cs_ip_overlap_reopened", ip: ip_key)
      render json: success_json
    end

    def pairs
      render json: { pairs: Pairs.list }
    end

    # Ausnahme anlegen: user_ids[] oder usernames[] (mind. zwei Konten;
    # bei mehr werden alle Paare zwischen ihnen angelegt)
    def create_pair
      ids =
        if params[:usernames].present?
          names = Array(params[:usernames]).map { |n| n.to_s.strip.delete_prefix("@") }.reject(&:blank?)
          users = names.map { |n| User.find_by_username(n) }
          if users.any?(&:nil?)
            missing = names.zip(users).select { |_, u| u.nil? }.map(&:first)
            return render_json_error(I18n.t("cs_ip_logger.errors.unknown_users", users: missing.join(", ")))
          end
          users.map(&:id)
        else
          Array(params[:user_ids]).map(&:to_i)
        end
      ids = ids.select(&:positive?).uniq
      if ids.size < 2 || ids.size > 10
        return render_json_error(I18n.t("cs_ip_logger.errors.pair_size"))
      end

      Pairs.add(ids, note: params[:note].to_s.strip[0, 500], by: current_user)
      log("cs_ip_pair_added", user_ids: ids.join(","), note: params[:note].to_s[0, 500])
      render json: success_json
    end

    def destroy_pair
      removed = Pairs.remove(params[:id])
      raise Discourse::NotFound if removed.nil?
      log("cs_ip_pair_removed", user_ids: removed)
      render json: success_json
    end

    # q = Benutzername, IP-Adresse oder Netz (z. B. 1.2.3.0/24)
    def search
      query = params.require(:q).to_s.strip.delete_prefix("@")
      raise Discourse::InvalidParameters.new(:q) if query.blank? || query.length > 100

      if ip_query?(query)
        render json: { type: "ip" }.merge(Queries.for_ip(query))
      elsif (user = User.find_by_username(query))
        render json: { type: "user" }.merge(Queries.for_user(user))
      else
        render json: { type: "none", query: query }
      end
    end

    def user
      user = User.find_by(id: params[:user_id].to_i)
      raise Discourse::NotFound if user.nil?
      render json: Queries.for_user(user)
    end

    private

    # Im Staff-Protokoll (Admin → Logs → Staff-Aktionen) festhalten
    def log(type, details)
      StaffActionLogger.new(current_user).log_custom(type, details)
    rescue StandardError
      nil
    end

    def ensure_can_view
      return if current_user.admin?
      return if current_user.moderator? && SiteSetting.cs_ip_logger_moderators_can_view
      raise Discourse::InvalidAccess
    end

    def ip_query?(query)
      return false unless query.match?(%r{\A[0-9a-fA-F:.]+(/\d{1,3})?\z})
      IPAddr.new(query)
      true
    rescue IPAddr::Error
      false
    end
  end
end
