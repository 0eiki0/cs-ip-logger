import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { ajax } from "discourse/lib/ajax";
import { i18n } from "discourse-i18n";
import CsIpUserReport from "../../components/cs-ip-user-report";

// Admin-Seite eines Benutzers (/admin/users/…): Button "IP-Protokoll", der
// verknüpfte Konten und alle IPs des Kontos einblendet.
export default class CsIpLoggerUser extends Component {
  static shouldRender(_args, { siteSettings, currentUser }) {
    if (!siteSettings.cs_ip_logger_enabled || !currentUser) {
      return false;
    }
    return (
      currentUser.admin ||
      (currentUser.moderator && siteSettings.cs_ip_logger_moderators_can_view)
    );
  }

  @tracked open = false;
  @tracked report = null;
  @tracked loading = false;
  @tracked error = false;

  get user() {
    return this.args.outletArgs?.model || this.args.model;
  }

  @action
  async toggle() {
    this.open = !this.open;
    if (!this.open || !this.user?.id) {
      return;
    }
    this.loading = true;
    try {
      await this.reload();
    } finally {
      this.loading = false;
    }
  }

  @action
  async reload() {
    this.error = false;
    try {
      this.report = await ajax(`/cs-ip-logger/users/${this.user.id}.json`);
    } catch {
      this.error = true;
    }
  }

  <template>
    <div class="cs-ip-logger cs-ip-logger-user">
      <button
        type="button"
        class="btn btn-default cs-ip-logger-user__toggle"
        {{on "click" this.toggle}}
      >
        {{if
          this.open
          (i18n "cs_ip_logger.user.hide")
          (i18n "cs_ip_logger.user.button")
        }}
      </button>

      {{#if this.open}}
        {{#if this.loading}}
          <div class="spinner small"></div>
        {{else if this.error}}
          <p class="cs-ip-logger__error">{{i18n "cs_ip_logger.error"}}</p>
        {{else if this.report}}
          <CsIpUserReport
            @report={{this.report}}
            @onChanged={{this.reload}}
          />
        {{/if}}
      {{/if}}
    </div>
  </template>
}
