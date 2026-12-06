import avatar from "discourse/helpers/bound-avatar-template";
import { i18n } from "discourse-i18n";
import { adminUserUrl, formatTime, joinList } from "../lib/cs-ip-format";

// Ein Konto in den Listen: Avatar, Name, Status und – je nach Ansicht –
// genutzte IPs, gemeinsame IPs und Zeitraum.
<template>
  <div class="cs-ip-account">
    <a class="cs-ip-account__user" href={{adminUserUrl @account}}>
      {{avatar @account.avatar_template "small"}}
      <span class="cs-ip-account__username">{{@account.username}}</span>
      {{#if @account.name}}
        <span class="cs-ip-account__name">{{@account.name}}</span>
      {{/if}}
    </a>

    <span class="cs-ip-account__tags">
      {{#if @account.admin}}
        <span class="cs-ip-tag cs-ip-tag--staff">{{i18n
            "cs_ip_logger.status.admin"
          }}</span>
      {{else if @account.moderator}}
        <span class="cs-ip-tag cs-ip-tag--staff">{{i18n
            "cs_ip_logger.status.moderator"
          }}</span>
      {{/if}}
      {{#if @account.suspended}}
        <span class="cs-ip-tag cs-ip-tag--bad">{{i18n
            "cs_ip_logger.status.suspended"
          }}</span>
      {{/if}}
      {{#if @account.silenced}}
        <span class="cs-ip-tag cs-ip-tag--bad">{{i18n
            "cs_ip_logger.status.silenced"
          }}</span>
      {{/if}}
    </span>

    {{#if (has-block)}}
      <span class="cs-ip-account__actions">{{yield}}</span>
    {{/if}}

    <span class="cs-ip-account__meta">
      {{#if @account.shared_ips}}
        <span class="cs-ip-account__shared">
          {{i18n
            "cs_ip_logger.user.shared_ips"
            count=@account.shared_ips.length
          }}:
          <code>{{joinList @account.shared_ips}}</code>
        </span>
      {{else if @account.ips}}
        <code class="cs-ip-account__ips">{{joinList @account.ips}}</code>
      {{/if}}
      <span class="cs-ip-account__times">
        {{#if @account.first_seen_at}}
          {{i18n "cs_ip_logger.columns.first_seen"}}:
          {{formatTime @account.first_seen_at}}
          ·
        {{/if}}
        {{i18n "cs_ip_logger.columns.last_seen"}}:
        {{formatTime @account.last_seen_at}}
        ·
        {{i18n "cs_ip_logger.columns.registered"}}
        {{formatTime @account.created_at}}
      </span>
    </span>
  </div>
</template>
