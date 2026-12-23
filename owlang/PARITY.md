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

## What outsiders and members could do

| Change | Go bot | Scenario |
| --- | --- | --- |
| Stripe charges currencies without cents as they are | ¥5000 was charged as ¥500000 | `owner_protection`, `payments_test` |
| Stripe amounts are rounded to the cent | cut, so 19.99 could be charged as 19.98 | `invoices`, `payments_polling`, `payments_test` |
| Only administrators and the commission staff roles can use "Issue invoice" | everyone in the channel could, the client and the freelancer too | `owner_protection` |
| Without `github.webhook_secret` GitHub deliveries are refused with 403 | anyone who reached the port could post notifications | `owner_protection` |
| Direct playback cannot open addresses inside the bot's network, also not through a redirect, a playlist or a name that points there; `music.direct.allowed_hosts` lists exceptions such as `"radio.lan"` or `"10.0.0.5:8000"` | anyone in a voice channel could make the bot open them | `music_inside`, `music_test` |

## Data that could be lost

- A guild file that cannot be read is moved aside, not overwritten.
- Closing a ticket or commission with an empty field shows "—". Discord refused
  the Go bot's log, and the transcript with it. (`tickets`, `commissions`)
- Log fields are cut to Discord's 1024 characters; longer ones lost the entry.
- A commission closed while its messages were being posted stays closed.
- Minecraft link codes survive a restart, and a confirmation is only removed
  after the link was saved. (`minecraft_links`)
- A mute made while RabbitMQ is away is sent when it is back.

## Music

| Change | Go bot | Scenario |
| --- | --- | --- |
| A refused or expired voice session (close code 4006) ends the connection | the whole bot crashed at the next `/play` | `music_voice` |
| A song continues when the voice server restarts, or the call moves to another server or channel | the rest of the song was dropped | `music_kicked` |
| After a kick the next `/play` joins again | it "played" without a connection | `music_kicked` |
| Encryption nonces are never used twice | used again after a reconnect, which weakens AES-GCM | `music_kicked` |
| A lost Lavalink connection resumes its session and the song plays on | the song was skipped | `music_lavalink_drop` |
| A forgotten Lavalink session is replaced once | two readers then replaced each other's session every second, for good | `music_lavalink_drop` |
| Joining gives up after 30 seconds | waited for ever when Discord did not answer | `voice_test` in OWCord |
| With the direct backend `/pause` stops the sound and `/resume` goes on at the same place | they answered, but the music played on | `music_engine` |
| With the direct backend `/volume` is heard at once | from the next song on | `music_engine` |
| With the direct backend a search without `yt:` plays the first SoundCloud result that is more than a preview | always "JSON parse error" | `music_engine` |
| A song whose server breaks off goes on where it was, with a new address if needed | the rest was dropped | `music_engine_places` |
| No seven seconds of silence after each song | ffmpeg waited for more | `music_engine` |
| A link to an audio file shows its length, and `max_song_duration` counts for it | always `0:00` | `music_inside` |
| New: `/seek`, `/loop` and `/effect`, for both backends | - | `music_engine`, `music_engine_places`, `music_lavalink_engine` |
| The bot leaves two minutes after the last song | after two minutes in which the queue was empty once, even right after another song | `music_idle`, `music_engine` |
| One server's `/stop`, `/volume` and channel do not touch another server's music | the direct backend shared them | none |

The bot sends its own address without 50 zero bytes after it, and five packets of
silence after a song, as Discord asks.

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

## New

These are off unless the configuration asks for them, except the last two.

- OEssentials servers can connect over a WebSocket instead of RabbitMQ. (`minecraft_websocket`)
- `/discord link <code>` in the game also works over that WebSocket: the server needs neither
  the bot's files nor its MongoDB. (`minecraft_socket_links`, `minecraft_socket_mongo`)
- Joins, quits, deaths, advancements, starts and stops of the game. (`minecraft_websocket`)
- `/mc profile` with a page for each module of OEssentials, also live, and `/mc players`
  for everyone, over the WebSocket, RabbitMQ or RCON. (`minecraft_live`, `minecraft_rabbit`,
  `minecraft_oessentials`)
- A message from a game channel no longer repeats the name of the player.
- Without `mc_channel_id`, channels that not every player can read are not posted in
  Discord. The Go bot posted staff chat too. This needs the plugin version that marks them.

## Kept as they are

These look like mistakes in the Go bot. They were kept because changing them
changes what people pay or may do:

- Moderation commands rely on Discord's command permissions only.
- `/invoice list`, `/mc linked` and other lists fail once they pass 2000
  characters.
- `/purge` reports success even when Discord refuses.
- The chat bridge stays off when its first connection fails.
- `auto_mod` settings have no effect.
