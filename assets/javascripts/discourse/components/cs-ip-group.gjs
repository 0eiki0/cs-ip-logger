import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { ajax } from "discourse/lib/ajax";
import { popupAjaxError } from "discourse/lib/ajax-error";
import { i18n } from "discourse-i18n";
import { formatTime } from "../lib/cs-ip-format";
import CsIpAccount from "./cs-ip-account";

// Eine Überschneidung (IP/Netz mit mehreren Konten) samt Aktionen:
// erledigt / wieder öffnen / Konten als Ausnahme eintragen.
// @group, @onResolved = nach erfolgreicher Aktion (Eintrag aus der Liste nehmen)
export default class CsIpGroup extends Component {
  @tracked busy = false;
  @tracked pairFormOpen = false;
  @tracked pairNote = "";

  get pairLabels() {
    const names = new Map(
      this.args.group.accounts.map((a) => [a.id, a.username])
    );
    return (this.args.group.allowed_pairs || []).map(
      ([a, b]) => `${names.get(a) || a} + ${names.get(b) || b}`
    );
  }

  async run(request) {
    this.busy = true;
    try {
      await request();
      this.args.onResolved?.(this.args.group);
    } catch (error) {
      popupAjaxError(error);
    } finally {
      this.busy = false;
    }
  }

  @action
  markDone() {
    this.run(() =>
      ajax("/cs-ip-logger/reviews.json", {
        type: "POST",
        data: { ip: this.args.group.ip, user_ids: this.args.group.user_ids },
      })
    );
  }

  @action
  reopen() {
    this.run(() =>
      ajax("/cs-ip-logger/reviews.json", {
        type: "DELETE",
        data: { ip: this.args.group.ip },
      })
    );
  }

  @action
  togglePairForm() {
    this.pairFormOpen = !this.pairFormOpen;
  }

  @action
  updatePairNote(event) {
    this.pairNote = event.target.value;
  }

  @action
  savePair(event) {
    event?.preventDefault();
    this.run(() =>
      ajax("/cs-ip-logger/pairs.json", {
        type: "POST",
        data: {
          user_ids: this.args.group.accounts.map((a) => a.id),
          note: this.pairNote,
        },
      })
    );
  }

  <template>
    <section class="cs-ip-group {{if @group.reopened 'cs-ip-group--reopened'}}">
      <header class="cs-ip-group__header">
        <code class="cs-ip-group__ip">{{@group.ip}}</code>
        <span class="cs-ip-group__count">{{i18n
            "cs_ip_logger.overlaps.accounts"
            count=@group.user_count
          }}</span>
        {{#if @group.reopened}}
          <span class="cs-ip-tag cs-ip-tag--bad">{{i18n
              "cs_ip_logger.overlaps.reopened"
            }}</span>
        {{/if}}
        <span class="cs-ip-group__time">{{i18n
            "cs_ip_logger.columns.last_seen"
          }}:
          {{formatTime @group.last_seen_at}}</span>
      </header>

      {{#each @group.accounts as |account|}}
        <CsIpAccount @account={{account}} />
      {{/each}}

      {{#if this.pairLabels.length}}
        <div class="cs-ip-group__note">
          {{i18n "cs_ip_logger.pairs.existing_in_group"}}
          {{#each this.pairLabels as |label|}}
            <span class="cs-ip-tag">{{label}}</span>
          {{/each}}
        </div>
      {{/if}}

      {{#if @group.reviewed}}
        <div class="cs-ip-group__note">
          {{i18n
            "cs_ip_logger.overlaps.reviewed_by"
            username=@group.reviewed_by.username
            date=(formatTime @group.reviewed_at)
          }}
          {{#if @group.review_note}}– {{@group.review_note}}{{/if}}
        </div>
      {{/if}}

      <footer class="cs-ip-group__actions">
        {{#if @group.reviewed}}
          <button
            type="button"
            class="btn btn-default btn-small"
            disabled={{this.busy}}
            {{on "click" this.reopen}}
          >{{i18n "cs_ip_logger.overlaps.reopen"}}</button>
        {{else}}
          <button
            type="button"
            class="btn btn-primary btn-small"
            disabled={{this.busy}}
            {{on "click" this.markDone}}
          >{{i18n "cs_ip_logger.overlaps.mark_done"}}</button>
          <button
            type="button"
            class="btn btn-default btn-small"
            disabled={{this.busy}}
            {{on "click" this.togglePairForm}}
          >{{i18n "cs_ip_logger.pairs.add_from_group"}}</button>
        {{/if}}
      </footer>

      {{#if this.pairFormOpen}}
        <form class="cs-ip-group__pair-form" {{on "submit" this.savePair}}>
          <p>{{i18n "cs_ip_logger.pairs.group_hint"}}</p>
          <input
            type="text"
            maxlength="500"
            value={{this.pairNote}}
            placeholder={{i18n "cs_ip_logger.pairs.note_placeholder"}}
            {{on "input" this.updatePairNote}}
          />
          <button
            type="submit"
            class="btn btn-primary btn-small"
            disabled={{this.busy}}
          >{{i18n "cs_ip_logger.pairs.save"}}</button>
          <button
            type="button"
            class="btn btn-flat btn-small"
            {{on "click" this.togglePairForm}}
          >{{i18n "cs_ip_logger.pairs.cancel"}}</button>
        </form>
      {{/if}}
    </section>
  </template>
}
