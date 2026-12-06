import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { ajax } from "discourse/lib/ajax";
import { i18n } from "discourse-i18n";
import CsIpGroup from "./cs-ip-group";

// Übersicht der Überschneidungen mit zwei Listen: offen und erledigt.
export default class CsIpOverlaps extends Component {
  @tracked status = "open";
  @tracked groups = [];
  @tracked hasMore = false;
  @tracked loading = false;
  @tracked error = false;

  constructor() {
    super(...arguments);
    this.load(true);
  }

  get isOpen() {
    return this.status === "open";
  }

  // Ab der Anzahl schon geladener Einträge weiterladen – so stimmt die
  // Position auch, wenn zwischendurch Einträge abgearbeitet wurden.
  async load(reset = false) {
    this.loading = true;
    this.error = false;
    const status = this.status;
    try {
      const result = await ajax("/cs-ip-logger/overlaps.json", {
        data: { offset: reset ? 0 : this.groups.length, status },
      });
      if (status !== this.status) {
        return; // inzwischen umgeschaltet
      }
      this.groups = reset ? result.groups : [...this.groups, ...result.groups];
      this.hasMore = result.has_more;
    } catch {
      this.error = true;
    } finally {
      this.loading = false;
    }
  }

  @action
  showOpen() {
    this.switchTo("open");
  }

  @action
  showDone() {
    this.switchTo("done");
  }

  switchTo(status) {
    if (this.status === status) {
      return;
    }
    this.status = status;
    this.groups = [];
    this.load(true);
  }

  @action
  loadMore() {
    this.load();
  }

  // Nach "erledigt", "wieder öffnen" oder "Ausnahme" aus dieser Liste nehmen
  @action
  removeGroup(group) {
    this.groups = this.groups.filter((g) => g !== group);
  }

  <template>
    <div class="cs-ip-logger cs-ip-overlaps">
      <p class="cs-ip-logger__intro">{{i18n
          "cs_ip_logger.overlaps.description"
        }}</p>

      <div class="cs-ip-switch">
        <button
          type="button"
          class="btn {{if this.isOpen 'btn-primary' 'btn-default'}}"
          {{on "click" this.showOpen}}
        >{{i18n "cs_ip_logger.overlaps.open"}}</button>
        <button
          type="button"
          class="btn {{if this.isOpen 'btn-default' 'btn-primary'}}"
          {{on "click" this.showDone}}
        >{{i18n "cs_ip_logger.overlaps.done"}}</button>
      </div>

      {{#each this.groups as |group|}}
        <CsIpGroup @group={{group}} @onResolved={{this.removeGroup}} />
      {{else}}
        {{#unless this.loading}}
          {{#unless this.error}}
            <p class="cs-ip-logger__empty">
              {{#if this.isOpen}}
                {{i18n "cs_ip_logger.overlaps.empty"}}
              {{else}}
                {{i18n "cs_ip_logger.overlaps.empty_done"}}
              {{/if}}
            </p>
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
