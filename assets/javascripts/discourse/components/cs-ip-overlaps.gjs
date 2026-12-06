import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { ajax } from "discourse/lib/ajax";
import { i18n } from "discourse-i18n";
import { formatTime } from "../lib/cs-ip-format";
import CsIpAccount from "./cs-ip-account";

// Übersicht: alle IPs/Netze, die von mehreren Konten genutzt wurden,
// die zuletzt aktiven zuerst.
export default class CsIpOverlaps extends Component {
  @tracked groups = [];
  @tracked page = 0;
  @tracked hasMore = false;
  @tracked loading = false;
  @tracked error = false;

  constructor() {
    super(...arguments);
    this.load(0);
  }

  async load(page) {
    this.loading = true;
    this.error = false;
    try {
      const result = await ajax("/cs-ip-logger/overlaps.json", {
        data: { page },
      });
      this.groups =
        page === 0 ? result.groups : [...this.groups, ...result.groups];
      this.page = page;
      this.hasMore = result.has_more;
    } catch {
      this.error = true;
    } finally {
      this.loading = false;
    }
  }

  @action
  loadMore() {
    this.load(this.page + 1);
  }

  <template>
    <div class="cs-ip-logger cs-ip-overlaps">
      <p class="cs-ip-logger__intro">{{i18n
          "cs_ip_logger.overlaps.description"
        }}</p>

      {{#each this.groups as |group|}}
        <section class="cs-ip-group">
          <header class="cs-ip-group__header">
            <code class="cs-ip-group__ip">{{group.ip}}</code>
            <span class="cs-ip-group__count">{{i18n
                "cs_ip_logger.overlaps.accounts"
                count=group.user_count
              }}</span>
            <span class="cs-ip-group__time">{{i18n
                "cs_ip_logger.columns.last_seen"
              }}:
              {{formatTime group.last_seen_at}}</span>
          </header>
          {{#each group.accounts as |account|}}
            <CsIpAccount @account={{account}} />
          {{/each}}
        </section>
      {{else}}
        {{#unless this.loading}}
          {{#unless this.error}}
            <p class="cs-ip-logger__empty">{{i18n
                "cs_ip_logger.overlaps.empty"
              }}</p>
          {{/unless}}
        {{/unless}}
      {{/each}}

      {{#if this.error}}
        <p class="cs-ip-logger__error">{{i18n "cs_ip_logger.error"}}</p>
      {{/if}}

      {{#if this.loading}}
        <div class="spinner small"></div>
      {{else if this.hasMore}}
        <button
          type="button"
          class="btn btn-default cs-ip-logger__more"
          {{on "click" this.loadMore}}
        >{{i18n "cs_ip_logger.overlaps.load_more"}}</button>
      {{/if}}
    </div>
  </template>
}
