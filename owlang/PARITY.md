# Where the OWLang bot differs from the Go bot

Commands, texts, embeds, button ids, configuration and stored data are the
same. The tests compare both bots request by request; `deliberate.txt` in a
scenario lists the differences below as the tests see them.

## Protections that could be bypassed

| Change | Go bot | Scenario |
| --- | --- | --- |
| Links and scams are also checked when a message is edited within 5 minutes | an edit was never checked | `protection_hardening` |
| Forwarded messages are read | seen as empty | `protection_hardening` |
| Links to IP addresses and international domains, Unicode dots and letters, invites with a port or `/../` | not recognised | `protection_hardening` |
| Scam phrases in styled or Cyrillic letters | not recognised | `protection_hardening` |
| Bridged Minecraft chat can only ping users | a player could ping `@everyone` and roles | `minecraft_bridge` |

## Payments

| Change | Go bot | Scenario |
| --- | --- | --- |
| A webhook that is not proven genuine is confirmed with the gateway first; if that is impossible the answer is 503 and the gateway sends it again | PayPal webhooks were never verified, Stripe and Coinbase ones not without a secret: anyone could mark an invoice as paid | `payments_webhook`, `payments_hardening` |
| Events without an invoice id are ignored | settled the first unpaid invoice without an id | `payments_hardening` |
| Stripe signatures older than 5 minutes are refused | could be replayed at any time | `payments_hardening` |
| An invoice is settled and announced once, also when a webhook and the poller meet, or the bot stops in between | could be announced twice, or never | `payments_test` |
| If saving fails the invoice stays unpaid and the webhook is retried | the payment was lost at the next restart | `payments_test` |
| `NaN`, `Inf` and hexadecimal amounts are refused | accepted, then the guild file could not be saved | `invoices`, `commissions` |

## Data that could be lost

- A guild file that cannot be read is moved aside, not overwritten.
- Closing a ticket or commission with an empty field shows "—". Discord refused
  the Go bot's log, and the transcript with it. (`tickets`, `commissions`)
- Log fields are cut to Discord's 1024 characters; longer ones lost the entry.
- A commission closed while its messages were being posted stays closed.
- Minecraft link codes survive a restart, and a confirmation is only removed
  after the link was saved. (`minecraft_links`)
- A mute made while RabbitMQ is away is sent when it is back.

## Other fixes

- `/lock` and `/unlock` keep the other permissions of @everyone. The Go bot
  replaced them, which could make a private channel visible. (`moderation_audit`)
- `/unban` only takes a numeric id. (`moderation_audit`)
- Ban and kick reasons are sent in the audit log header and the days of messages
  to delete in the body, as Discord's current API asks. (`moderation_audit`)
- Long RCON answers are read completely. The rest used to become the answer to
  the next command. (`minecraft_long`)
- `{member_count}` in custom commands is the real count; the Go bot shows 0.
- Error texts of network failures are worded differently.

## Kept as they are

These look like mistakes in the Go bot. They were kept because changing them
changes what people pay or may do:

- Stripe amounts are always multiplied by 100, also for currencies without
  cents: an invoice of ¥5000 is charged as ¥500000.
- Stripe amounts are cut to the cent instead of rounded: 19.99 can be charged
  as 19.98.
- Anyone who can see a commission channel can press "Issue invoice".
- Moderation commands rely on Discord's command permissions only.
- `/invoice list`, `/mc linked` and other lists fail once they pass 2000
  characters.
- `/purge` reports success even when Discord refuses.
- The chat bridge stays off when its first connection fails.
- `auto_mod` settings have no effect.
