# Architecture

One native program, written in OWLang. `owlang/main.ow` reads the options and the
configuration, opens the storage and connects to Discord. `owlang/modules/Bot.ow`
says which feature handles which command, button and event; it is the only file
that knows all features.

## Layers

| Layer | Where | What it does |
| --- | --- | --- |
| Runtime | `native-system/` in [ow-lang](https://github.com/OW-Programing-Language/ow-lang) | tasks, HTTP, WebSocket, JSON, SQLite, and the optional parts for RabbitMQ, MongoDB and voice |
| Discord | `native/` in [OWCord](https://github.com/OW-Programing-Language/OWCord) | gateway, REST with rate limits, cache, voice |
| Base | `Config`, `Lang`, `Database`, `Backup`, `Common` | configuration and guild files, texts, warnings and cases, copies of the data, small helpers |
| Features | the other files in `owlang/modules/` | see below |

`owlang/dependencies.lock.yml` pins the exact versions of the first two.

## Features

| Feature | Files |
| --- | --- |
| Moderation | `Moderation` |
| Message protection | `Protection` connects `NoPing`, `LinkFilter` and `AntiScam`; they share `Guard` and `Links` |
| Community | `Community` (welcome, counting, invites), `Roles`, `Utility`, `Giveaways` |
| Tickets | `Tickets`, `TicketOverflow` |
| Commissions | `Commissions` connects `CommissionChannel`, `CommissionQuotes` and `CommissionMessages`; they share `CommissionText` and `CommissionHelpers` |
| Payments | `Invoices`, `Payments`, and the providers `PayPal`, `Stripe` and `Coinbase` on top of `Gateway` |
| Minecraft | `Minecraft`, `Rcon`, `McLinks`, `ChatBridge` (RabbitMQ), `GameLink` (WebSocket server for OEssentials), `PlayerProfile` (profile pages, also live) |
| GitHub | `Github` |
| Music | `Music`, with the backends `DirectAudio` (finds songs) with `DirectPlayer` (plays them), and `Lavalink`; they share `MusicText`. `MediaGuard` keeps yt-dlp and ffmpeg out of the bot's network |

A feature imports the base and, where the table says so, its own helpers. Two
features use another one: commissions use tickets and payments, and moderation
tells Minecraft about mutes.

## Rules

- Every event handler runs as its own task. Only one task runs OWLang code at a
  time, and another can take over only inside a call that waits (HTTP, sleep,
  database server). So a value read before such a call may be outdated after it.
- Functions that answer a command, button or form are called `<feature>_slash`,
  `<feature>_component` and `<feature>_modal`. They return 1 when the name was theirs.
- `config.json`, `lang.yml`, the files in `data/` and the database tables keep the
  format of the Go bot.
- Differences from the Go bot are listed in `owlang/PARITY.md` and checked by the tests.
