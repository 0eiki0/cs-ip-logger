# frozen_string_literal: true

# name: cs-ip-logger
# about: Protokolliert die IP-Adressen angemeldeter Nutzer und zeigt IP-Überschneidungen (mögliche Doppelaccounts) für das Team an.
# version: 1.0.0
# authors: CS
# url: https://github.com/0eiki0/cs-ip-logger
# required_version: 3.4.0

enabled_site_setting :cs_ip_logger_enabled

register_asset "stylesheets/cs-ip-logger.scss"
register_svg_icon "network-wired"

module ::CsIpLogger
  PLUGIN_NAME = "cs-ip-logger"
end

require_relative "lib/cs_ip_logger/engine"

after_initialize do
  require_relative "lib/cs_ip_logger/recorder"
  require_relative "lib/cs_ip_logger/queries"
  require_relative "lib/cs_ip_logger/pairs"
  require_relative "lib/cs_ip_logger/user_ip_patch"
  require_relative "app/controllers/cs_ip_logger/admin_controller"
  require_relative "app/jobs/scheduled/cs_ip_logger_cleanup"

  add_admin_route "cs_ip_logger.title", "cs-ip-logger", use_new_show_route: true

  # Discourse meldet die aktuelle IP angemeldeter Nutzer (etwa einmal pro
  # Minute aktiver Nutzung) an User.update_ip_address! – dort klinken wir uns ein.
  reloadable_patch do
    unless User.singleton_class.ancestors.include?(CsIpLogger::UserIpPatch)
      User.singleton_class.prepend(CsIpLogger::UserIpPatch)
    end
  end

  # Registrierungs-IP gleich beim Anlegen des Kontos festhalten
  on(:user_created) do |user|
    CsIpLogger::Recorder.record(user.id, user.registration_ip_address, force: true)
  end

  # Gelöschte oder anonymisierte Konten: Einträge entfernen
  on(:user_destroyed) do |user|
    CsIpLogger::Recorder.forget(user.id)
    CsIpLogger::Pairs.forget_user(user.id)
  end
  on(:user_anonymized) do |data|
    user = data.is_a?(Hash) ? data[:user] : data
    if user
      CsIpLogger::Recorder.forget(user.id)
      CsIpLogger::Pairs.forget_user(user.id)
    end
  end
end
