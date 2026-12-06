import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { ajax } from "discourse/lib/ajax";
import { i18n } from "discourse-i18n";
import CsIpAccount from "./cs-ip-account";
import CsIpUserReport from "./cs-ip-user-report";

// Suche nach Benutzername (→ Bericht zum Konto) oder IP/Netz (→ alle Konten)
export default class CsIpSearch extends Component {
  @tracked query = "";
  @tracked result = null;
  @tracked loading = false;
  @tracked error = false;

  @action
  updateQuery(event) {
    this.query = event.target.value;
  }

  @action
  async search(event) {
    event?.preventDefault();
    const q = this.query.trim();
    if (!q) {
      return;
    }
    this.loading = true;
    this.error = false;
    try {
      this.result = await ajax("/cs-ip-logger/search.json", { data: { q } });
    } catch {
      this.result = null;
      this.error = true;
    } finally {
      this.loading = false;
    }
  }

  <template>
    <div class="cs-ip-logger cs-ip-search">
      <p class="cs-ip-logger__intro">{{i18n
          "cs_ip_logger.search.description"
        }}</p>

      <form class="cs-ip-search__form" {{on "submit" this.search}}>
        <input
          type="text"
          value={{this.query}}
          placeholder={{i18n "cs_ip_logger.search.placeholder"}}
          autocomplete="off"
          {{on "input" this.updateQuery}}
        />
        <button
          type="submit"
          class="btn btn-primary"
          disabled={{this.loading}}
        >{{i18n "cs_ip_logger.search.submit"}}</button>
      </form>

      {{#if this.loading}}
        <div class="spinner small"></div>
      {{else if this.error}}
        <p class="cs-ip-logger__error">{{i18n "cs_ip_logger.error"}}</p>
      {{else if this.result}}
        {{#if (eqType this.result "user")}}
          <div class="cs-ip-search__user">
            <CsIpAccount @account={{this.result.user}} />
          </div>
          <CsIpUserReport
            @report={{this.result}}
            @onChanged={{this.search}}
          />
        {{else if (eqType this.result "ip")}}
          <h3><code>{{this.result.ip}}</code></h3>
          {{#each this.result.accounts as |account|}}
            <CsIpAccount @account={{account}} />
          {{else}}
            <p class="cs-ip-logger__empty">{{i18n
                "cs_ip_logger.search.no_accounts"
              }}</p>
          {{/each}}
        {{else}}
          <p class="cs-ip-logger__empty">{{i18n
              "cs_ip_logger.search.none"
              query=this.result.query
            }}</p>
        {{/if}}
      {{/if}}
    </div>
  </template>
}

function eqType(result, type) {
  return result?.type === type;
}
