# cs-ip-logger

Discourse-Plugin für das Team: speichert die IP-Adressen angemeldeter Nutzer
und zeigt an, welche Konten dieselbe IP genutzt haben (mögliche Doppelaccounts).

## Funktionen

- **Protokoll:** Für jedes Konto werden die genutzten IP-Adressen mit erster
  und letzter Nutzung gespeichert (höchstens alle 5 Minuten ein Schreibzugriff
  pro Nutzer und IP). Die Registrierungs-IP wird beim Anlegen des Kontos erfasst.
- **Sofort Daten:** Bei der Installation werden die IPs übernommen, die
  Discourse schon kennt (letzte IP, Registrierungs-IP, IP-Verlauf).
- **Überschneidungen** (Admin → Plugins → IP-Protokoll → Überschneidungen):
  alle IPs, die von mehreren Konten genutzt wurden, mit Status der Konten
  (gesperrt, stummgeschaltet, Team).
- **Abarbeiten:** Jede Überschneidung kann als „erledigt“ markiert werden und
  rutscht dann in die Liste „Erledigt“ (mit Name und Datum, rückgängig über
  „Wieder öffnen“). Kommt später ein neues Konto auf dieselbe IP dazu, ist der
  Eintrag automatisch wieder offen.
- **Ausnahmen** (Reiter „Ausnahmen“, direkt an einer Überschneidung oder auf
  der Benutzerseite): Kontenpaare wie Geschwister über einen Anschluss lösen
  keine Meldung mehr aus. Taucht ein weiteres Konto auf derselben IP auf, wird
  die Überschneidung trotzdem gemeldet.
- Erledigt-Markierungen und Ausnahmen landen im Staff-Protokoll
  (Admin → Logs → Staff-Aktionen).
- **Suche** (Admin → Plugins → IP-Protokoll → Suche): Benutzername → alle IPs
  und verknüpften Konten; IP oder Netz (z. B. `1.2.3.0/24`) → alle Konten.
- **Benutzerseite** (Admin → Benutzer → Konto): Button „IP-Protokoll“ mit
  verknüpften Konten und allen IPs des Kontos.
- **Automatisches Löschen** nach einer einstellbaren Frist (Standard 90 Tage
  ohne erneute Nutzung). Einträge gelöschter oder anonymisierter Konten werden
  sofort entfernt.

## Einstellungen

| Einstellung | Standard | Bedeutung |
| --- | --- | --- |
| `cs_ip_logger_enabled` | an | Plugin an/aus |
| `cs_ip_logger_retention_days` | 90 | Löschfrist in Tagen |
| `cs_ip_logger_moderators_can_view` | aus | Moderatoren sehen den Bereich auf der Benutzerseite |
| `cs_ip_logger_match_subnet` | aus | gleiches Netz (IPv4 /24, IPv6 /64) statt exakt gleicher IP vergleichen |
| `cs_ip_logger_ignored_ips` | leer | IPs/Netze, die nie als Überschneidung zählen |

## Installation

In der `app.yml` des Discourse-Containers unter `hooks → after_code`:

```yaml
          - git clone https://github.com/0eiki0/cs-ip-logger.git
```

Ist das Repository privat, muss der Server darauf zugreifen können (z. B. über
einen Deploy-Key oder einen Token in der URL). Danach `./launcher rebuild app`.

## Hinweise

- **Gleiche IP heißt nicht gleiche Person.** Familien, WGs, Schulen,
  Mobilfunk (CGNAT) und VPNs teilen sich oft eine IP. Bekannte
  Gemeinschafts-Anschlüsse am besten unter `cs_ip_logger_ignored_ips` eintragen.
- **Datenschutz (DSGVO):** IP-Adressen sind personenbezogene Daten. Das
  Speichern zur Missbrauchsabwehr sollte in der Datenschutzerklärung stehen
  (Zweck, Speicherdauer). Die Löschfrist sorgt für die Datensparsamkeit.
- Erledigt-Markierungen gelten für die angezeigte IP bzw. das Netz. Wird
  `cs_ip_logger_match_subnet` umgestellt, erscheinen die Einträge neu als offen.
- Discourse selbst speichert weiterhin seine eigenen IP-Daten; das Plugin
  ändert daran nichts.
