# frozen_string_literal: true

require "ipaddr"

module ::CsIpLogger
  class AdminController < ::Admin::StaffController
    requires_plugin PLUGIN_NAME

    before_action :ensure_can_view

    def overlaps
      render json: Queries.overlaps(page: params[:page])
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
