import { i18n } from "discourse-i18n";
import { formatTime } from "../lib/cs-ip-format";
import CsIpAccount from "./cs-ip-account";

// Bericht zu einem Konto: verknüpfte Konten (gleiche IP) und alle IPs.
// @report = Antwort von /cs-ip-logger/users/:id bzw. Suche nach Benutzername
<template>
  <div class="cs-ip-report">
    <h3>{{i18n "cs_ip_logger.user.linked"}}</h3>
    {{#each @report.linked_accounts as |account|}}
      <CsIpAccount @account={{account}} />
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
      <p class="cs-ip-logger__empty">{{i18n "cs_ip_logger.user.no_ips"}}</p>
    {{/if}}
  </div>
</template>
