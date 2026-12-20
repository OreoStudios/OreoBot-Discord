# Go to OWLang migration

The OWLang bot in `owlang/` replaces the Go bot, whose last version is commit
`888cbf7`. It is written in OWLang, uses
[OWCord](https://github.com/OW-Programing-Language/OWCord) for Discord and is
compiled through LLVM to one native program. A JDK is needed to compile, never
to run.

A feature counts as ported when the OWLang bot and the original Go bot send the
same requests and leave the same files and database rows for the same events
(`owlang/tests`, run by CI under AddressSanitizer, UndefinedBehaviorSanitizer
and ThreadSanitizer). Nothing has been run against the real Discord or payment
services from CI.

| Phase | Go source | OWLang | Upstream work | State |
| --- | --- | --- | --- | --- |
| 1 Foundation | `modules/config`, `modules/persistence`, `modules/localization`, `modules/shared` | `Config`, `Database`, `Lang`, `Common`, `build.sh` | [ow-lang#75](https://github.com/OW-Programing-Language/ow-lang/pull/75), [#76](https://github.com/OW-Programing-Language/ow-lang/pull/76), [#77](https://github.com/OW-Programing-Language/ow-lang/pull/77), [#78](https://github.com/OW-Programing-Language/ow-lang/pull/78) | unit tests pass |
| 2 Discord runtime | `main.go`, `modules/discord/bot`, `handlers/commands.go`, `utility.go`, `verify.go` | `main.ow`, `Bot`, `Utility` | [OWCord#23](https://github.com/OW-Programing-Language/OWCord/pull/23) | parity: `lifecycle`; exit codes, restart and shutdown: `cli.sh` |
| 3 Commands and community | `handlers/welcome.go`, `invites.go`, `autorole.go`, `github.go` | `Community`, `Utility`, `Roles`, `Github` | [OWCord#23](https://github.com/OW-Programing-Language/OWCord/pull/23), [#25](https://github.com/OW-Programing-Language/OWCord/pull/25) | parity: `core`, `roles`, `github` |
| 4 Moderation and anti-scam | `modules/moderation`, `modules/antiscam`, `handlers/linkfilter.go`, `noping.go` | `Moderation`, `Protection`, `AntiScam`, `LinkFilter`, `NoPing`, `Links`, `Guard` | [ow-lang#79](https://github.com/OW-Programing-Language/ow-lang/pull/79) | parity: `moderation*`, `antiscam*`, `linkfilter*`, `noping*`, `protection*`; `moderation_test` |
| 5 Tickets and commissions | `modules/tickets`, `modules/commissions` | `Tickets`, `TicketOverflow`, `Commission*` | [OWCord#25](https://github.com/OW-Programing-Language/OWCord/pull/25) | parity: `tickets`, `ticket_overflow`, `commissions`, `commission_footer`; `support_test` |
| 6 Payments | `modules/payments`, invoices of `modules/commissions` | `Payments`, `Gateway`, `PayPal`, `Stripe`, `Coinbase`, `Invoices` | [ow-lang#79](https://github.com/OW-Programing-Language/ow-lang/pull/79) | parity: `payments_*`, `invoices*`; `payments_test`. No real gateway was used |
| 7 Music | `modules/music`, `modules/discord` voice | `Music`, `DirectAudio`, `Lavalink`, `MusicText` | [ow-lang#81](https://github.com/OW-Programing-Language/ow-lang/pull/81), [#82](https://github.com/OW-Programing-Language/ow-lang/pull/82), [OWCord#26](https://github.com/OW-Programing-Language/OWCord/pull/26) | parity: `music_*` (11 scenarios) with real ffmpeg and a mock voice server that decrypts every packet; `music_test`. No real voice server, yt-dlp site or Lavalink was used |
| 8 Minecraft | `modules/minecraft`, `handlers/mc_link_store.go` | `Minecraft`, `Rcon`, `McLinks`, `ChatBridge` | [ow-lang#79](https://github.com/OW-Programing-Language/ow-lang/pull/79), [#80](https://github.com/OW-Programing-Language/ow-lang/pull/80), [OWCord#25](https://github.com/OW-Programing-Language/OWCord/pull/25) | parity: `minecraft*` (7 scenarios) with real RabbitMQ and MongoDB servers; `minecraft_test` |
| 9 Giveaways and persistence | `modules/giveaways`, `modules/persistence` | `Giveaways`, `Database`, `Backup` | [ow-lang#79](https://github.com/OW-Programing-Language/ow-lang/pull/79) | parity: `giveaways`, `storage_sqlite`, `storage_files`; `storage_test` |
| 10 Release | `main.go`, build scripts | `Dockerfile`, `release.yml`, `bench.sh` | none | the static program passes the same scenarios and starts in the image that Pterodactyl uses |

## Switching a server

1. Stop the Go bot and copy its directory.
2. Replace `bot.bin`. `config.json`, `lang.yml` and `data/` stay as they are.
3. Start it.

To go back, stop the bot and put the old `bot.bin` back: the Go bot reads what
the new one wrote (checked with every scenario that restarts). [`owlang/PARITY.md`](owlang/PARITY.md) lists every
difference in behaviour, and the mistakes of the Go bot that were kept.

## Measured

Both bots with the same configuration, on the same machine, against a local
stand-in for Discord (`owlang/tests/bench.sh`). One burst is 5000 messages and
250 commands at once.

| | Go | OWLang |
| --- | --- | --- |
| Answer to a command, median | 1.2 ms | 0.6 ms |
| Answer to a command, 99 of 100 | 1.8 ms | 0.9 to 1.1 ms |
| Burst, until the last answer | 180 ms | 239 ms |
| Processor time for a burst | 840 ms | 270 ms, then 1.8 s in the background |
| Memory under this load | 56 to 84 MB | 35 MB |
| Program | 24 MB | 11 MB, all libraries included |

Endurance: 2 million messages and 100,000 commands in 400 bursts, with the
connection cut after each one. Every command was answered. Memory levelled off
at 94 to 97 MB; after a quiet moment the bot itself holds 4 to 6 MB of it,
however long it ran.

## Not verified

No test used the real Discord, a real payment provider, a real Minecraft server,
Discord's voice servers, a Lavalink server or a download from a music site.
Try these on a test server before the bot replaces the old one.
