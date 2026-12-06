import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { fn } from "@ember/helper";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { ajax } from "discourse/lib/ajax";
import { popupAjaxError } from "discourse/lib/ajax-error";
import { i18n } from "discourse-i18n";
import { formatTime } from "../lib/cs-ip-format";
import CsIpAccount from "./cs-ip-account";

// Bericht zu einem Konto: verknüpfte Konten (gleiche IP) und alle IPs.
// @report = Antwort von /cs-ip-logger/users/:id bzw. Suche nach Benutzername
// @onChanged = nach Ausnahme anlegen/entfernen (Bericht neu laden)
export default class CsIpUserReport extends Component {
  @tracked busyId = null;

  async run(id, request) {
    this.busyId = id;
    try {
      await request();
      await this.args.onChanged?.();
    } catch (error) {
      popupAjaxError(error);
    } finally {
      this.busyId = null;
    }
  }

  @action
  allow(account) {
    this.run(account.id, () =>
      ajax("/cs-ip-logger/pairs.json", {
        type: "POST",
        data: { user_ids: [this.args.report.user.id, account.id] },
      })
    );
  }

  @action
  disallow(account) {
    this.run(account.id, () =>
      ajax(`/cs-ip-logger/pairs/${account.allowed_pair_id}.json`, {
        type: "DELETE",
      })
    );
  }

  @action
  isBusy(account) {
    return this.busyId === account.id;
  }

  <template>
    <div class="cs-ip-report">
      <h3>{{i18n "cs_ip_logger.user.linked"}}</h3>
      {{#each @report.linked_accounts as |account|}}
        <CsIpAccount @account={{account}}>
          {{#if account.allowed_pair_id}}
            <span class="cs-ip-tag cs-ip-tag--ok" title={{account.allowed_note}}>
              {{i18n "cs_ip_logger.pairs.tag"}}
              {{#if account.allowed_note}}({{account.allowed_note}}){{/if}}
            </span>
            <button
              type="button"
              class="btn btn-flat btn-small"
              disabled={{this.isBusy account}}
              {{on "click" (fn this.disallow account)}}
            >{{i18n "cs_ip_logger.pairs.remove"}}</button>
          {{else}}
            <button
              type="button"
              class="btn btn-default btn-small"
              disabled={{this.isBusy account}}
              {{on "click" (fn this.allow account)}}
            >{{i18n "cs_ip_logger.pairs.add_short"}}</button>
          {{/if}}
        </CsIpAccount>
      {{else}}
        <p class="cs-ip-logger__empty">{{i18n
            "cs_ip_logger.user.no_linked"
          }}</p>
      {{/each}}

      <h3>{{i18n "cs_ip_logger.user.ips"}}</h3>
      {{#if @report.ips.length}}
        <table class="cs-ip-table">
          <thead>
            <tr>
              <th>{{i18n "cs_ip_logger.columns.ip"}}</th>
              <th>{{i18n "cs_ip_logger.columns.first_seen"}}</th>
              <th>{{i18n "cs_ip_logger.columns.last_seen"}}</th>
              <th></th>
            </tr>
          </thead>
          <tbody>
            {{#each @report.ips as |row|}}
              <tr class={{if row.shared_with "cs-ip-table__shared"}}>
                <td><code>{{row.ip}}</code></td>
                <td>{{formatTime row.first_seen_at}}</td>
                <td>{{formatTime row.last_seen_at}}</td>
                <td>
                  {{#if row.ignored}}
                    <span class="cs-ip-tag">{{i18n
                        "cs_ip_logger.user.ignored"
                      }}</span>
                  {{else if row.shared_with}}
                    <span class="cs-ip-tag cs-ip-tag--bad">{{i18n
                        "cs_ip_logger.user.shared_with"
                        count=row.shared_with
                      }}</span>
                  {{/if}}
                </td>
              </tr>
            {{/each}}
          </tbody>
        </table>
      {{else}}
        <p class="cs-ip-logger__empty">{{i18n
            "cs_ip_logger.user.no_ips"
          }}</p>
      {{/if}}
    </div>
  </template>
}
