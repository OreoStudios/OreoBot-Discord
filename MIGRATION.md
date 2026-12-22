# Go to OWLang migration

The OWLang bot in `owlang/` replaces the Go bot. It is written in OWLang, uses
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
| 8 Minecraft | `modules/minecraft`, `handlers/mc_link_store.go` | `Minecraft`, `Rcon`, `McLinks`, `ChatBridge` | [ow-lang#79](https://github.com/OW-Programing-Language/ow-lang/pull/79), [#80](https://github.com/OW-Programing-Language/ow-lang/pull/80), [OWCord#25](https://github.com/OW-Programing-Language/OWCord/pull/25) | parity: `minecraft*` (7 scenarios) with real RabbitMQ and MongoDB servers; `minecraft_test` |
| 3 Commands and community | `handlers/welcome.go`, `invites.go`, `autorole.go`, `github.go` | `Community`, `Utility`, `Roles`, `Github` | [OWCord#23](https://github.com/OW-Programing-Language/OWCord/pull/23), [#25](https://github.com/OW-Programing-Language/OWCord/pull/25) | parity: `core`, `roles`, `github` |
| 9 Giveaways and persistence | `modules/giveaways`, `modules/persistence` | `Giveaways`, `Database`, `Backup` | [ow-lang#79](https://github.com/OW-Programing-Language/ow-lang/pull/79) | parity: `giveaways`, `storage_sqlite`, `storage_files`; `storage_test` |
| 4 Moderation and anti-scam | `modules/moderation`, `modules/antiscam`, `handlers/linkfilter.go`, `noping.go` | `Moderation`, `Protection`, `AntiScam`, `LinkFilter`, `NoPing`, `Links`, `Guard` | [ow-lang#79](https://github.com/OW-Programing-Language/ow-lang/pull/79) | parity: `moderation*`, `antiscam*`, `linkfilter*`, `noping*`, `protection*`; `moderation_test` |
| 5 Tickets and commissions | `modules/tickets`, `modules/commissions` | `Tickets`, `TicketOverflow`, `Commission*` | [OWCord#25](https://github.com/OW-Programing-Language/OWCord/pull/25) | parity: `tickets`, `ticket_overflow`, `commissions`, `commission_footer`; `support_test` |
| 6 Payments | `modules/payments`, invoices of `modules/commissions` | `Payments`, `Gateway`, `PayPal`, `Stripe`, `Coinbase`, `Invoices` | [ow-lang#79](https://github.com/OW-Programing-Language/ow-lang/pull/79) | parity: `payments_*`, `invoices*`; `payments_test`. No real gateway was used |
| 7 Music | `modules/music`, `modules/discord` voice | `Music`, `DirectAudio`, `Lavalink`, `MusicText` | [ow-lang#81](https://github.com/OW-Programing-Language/ow-lang/pull/81), [#82](https://github.com/OW-Programing-Language/ow-lang/pull/82), [OWCord#26](https://github.com/OW-Programing-Language/OWCord/pull/26) | parity: `music_*` (11 scenarios) with real ffmpeg and a mock voice server that decrypts every packet; `music_test`. No real voice server, yt-dlp site or Lavalink was used |
