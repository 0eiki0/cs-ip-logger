import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { on } from "@ember/modifier";
import { fn } from "@ember/helper";
import { action } from "@ember/object";
import { service } from "@ember/service";
import { ajax } from "discourse/lib/ajax";
import { popupAjaxError } from "discourse/lib/ajax-error";
import { i18n } from "discourse-i18n";
import { formatTime } from "../lib/cs-ip-format";
import CsIpAccount from "./cs-ip-account";

// Ausnahmen: Kontenpaare, die keine Meldung auslösen (z. B. Geschwister).
export default class CsIpPairs extends Component {
  @service dialog;

  @tracked pairs = [];
  @tracked loading = false;
  @tracked saving = false;
  @tracked error = false;
  @tracked first = "";
  @tracked second = "";
  @tracked note = "";

  constructor() {
    super(...arguments);
    this.load();
  }

  async load() {
    this.loading = true;
    this.error = false;
    try {
      const result = await ajax("/cs-ip-logger/pairs.json");
      this.pairs = result.pairs;
    } catch {
      this.error = true;
    } finally {
      this.loading = false;
    }
  }

  @action
  update(field, event) {
    this[field] = event.target.value;
  }

  @action
  async add(event) {
    event?.preventDefault();
    if (!this.first.trim() || !this.second.trim()) {
      return;
    }
    this.saving = true;
    try {
      await ajax("/cs-ip-logger/pairs.json", {
        type: "POST",
        data: {
          usernames: [this.first.trim(), this.second.trim()],
          note: this.note,
        },
      });
      this.first = "";
      this.second = "";
      this.note = "";
      await this.load();
    } catch (error) {
      popupAjaxError(error);
    } finally {
      this.saving = false;
    }
  }

  @action
  remove(pair) {
    this.dialog.yesNoConfirm({
      message: i18n("cs_ip_logger.pairs.remove_confirm", {
        first: pair.accounts[0].username,
        second: pair.accounts[1].username,
      }),
      didConfirm: async () => {
        try {
          await ajax(`/cs-ip-logger/pairs/${pair.id}.json`, {
            type: "DELETE",
          });
          this.pairs = this.pairs.filter((p) => p !== pair);
        } catch (error) {
          popupAjaxError(error);
        }
      },
    });
  }

  <template>
    <div class="cs-ip-logger cs-ip-pairs">
      <p class="cs-ip-logger__intro">{{i18n
          "cs_ip_logger.pairs.description"
        }}</p>

      <form class="cs-ip-pairs__form" {{on "submit" this.add}}>
        <input
          type="text"
          value={{this.first}}
          placeholder={{i18n "cs_ip_logger.pairs.first"}}
          autocomplete="off"
          {{on "input" (fn this.update "first")}}
        />
        <span>+</span>
        <input
          type="text"
          value={{this.second}}
          placeholder={{i18n "cs_ip_logger.pairs.second"}}
          autocomplete="off"
          {{on "input" (fn this.update "second")}}
        />
        <input
          type="text"
          class="cs-ip-pairs__note"
          maxlength="500"
          value={{this.note}}
          placeholder={{i18n "cs_ip_logger.pairs.note_placeholder"}}
          {{on "input" (fn this.update "note")}}
        />
        <button
          type="submit"
          class="btn btn-primary"
          disabled={{this.saving}}
        >{{i18n "cs_ip_logger.pairs.add"}}</button>
      </form>

      {{#each this.pairs as |pair|}}
        <section class="cs-ip-group cs-ip-pair">
          <header class="cs-ip-group__header">
            <span class="cs-ip-pair__note">{{if
                pair.note
                pair.note
                (i18n "cs_ip_logger.pairs.no_note")
              }}</span>
            <span class="cs-ip-group__time">
              {{i18n
                "cs_ip_logger.pairs.created_by"
                username=pair.created_by.username
                date=(formatTime pair.created_at)
              }}
            </span>
            <button
              type="button"
              class="btn btn-danger btn-small"
              {{on "click" (fn this.remove pair)}}
            >{{i18n "cs_ip_logger.pairs.remove"}}</button>
          </header>
          {{#each pair.accounts as |account|}}
            <CsIpAccount @account={{account}} />
          {{/each}}
        </section>
      {{else}}
        {{#unless this.loading}}
          {{#unless this.error}}
            <p class="cs-ip-logger__empty">{{i18n
                "cs_ip_logger.pairs.empty"
              }}</p>
          {{/unless}}
        {{/unless}}
      {{/each}}

      {{#if this.error}}
        <p class="cs-ip-logger__error">{{i18n "cs_ip_logger.error"}}</p>
      {{/if}}
      {{#if this.loading}}
        <div class="spinner small"></div>
      {{/if}}
    </div>
  </template>
}
