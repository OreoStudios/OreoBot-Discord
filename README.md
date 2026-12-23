# OreoBot

OreoBot is a feature-rich Discord bot for OreoStudios, written in [OWLang](https://github.com/OW-Programing-Language/ow-lang). It brings moderation, community tools, support tickets, commissions, giveaways, payments, music, and optional Minecraft integration together in one configurable application.

It is one native program of about 11 MB: no Java, Go, Python or Node is needed to run it (yt-dlp, an optional separate program, needs Python). It talks to Discord through [OWCord](https://github.com/OW-Programing-Language/OWCord). The bot used to be written in Go; [`MIGRATION.md`](MIGRATION.md) and [`owlang/PARITY.md`](owlang/PARITY.md) say what that means for existing servers. The last Go version is commit `888cbf7`.

## Features

- **Moderation and safety:** moderation commands, warnings and logs, anti-spam settings, no-ping controls, link filtering, phishing feed checks, and optional scam-image text scanning.
- **Community tools:** welcome and leave messages, invite tracking, autoroles, counting games, custom commands, and product role verification.
- **Tickets and commissions:** ticket panels and transcripts, commission requests and quotes, invoice workflows, and payment provider integrations.
- **Payments:** PayPal, Stripe, and Coinbase integrations, with polling or webhook notifications where supported by the provider configuration.
- **Giveaways:** create and manage giveaways, collect entries, and restore giveaway timers after a restart.
- **Music:** direct playback or a Lavalink backend, with a queue, seeking, repeat and sound effects.
- **Minecraft (optional):** RCON management, Discord-to-Minecraft account linking, and player profiles. With the OEssentials plugin, `/mc profile` has a page for every module and can follow the game live.
- **GitHub notifications (optional):** subscribe Discord channels to repository activity and releases.
- **Storage:** SQLite by default, optional MongoDB, and JSON-backed guild state.
- **Chat bridge (optional):** connect a Discord channel with Minecraft servers through RabbitMQ or a WebSocket, with joins, deaths and advancements.

Most optional features are disabled in the sample configuration. Configure and enable only the integrations you use.

## Quick start

### Requirements

- A Linux server (x86-64), or Docker
- A Discord application and bot token
- FFmpeg and yt-dlp if you use direct music playback
- The external services you enable, such as MongoDB, RabbitMQ, Lavalink, or payment providers

### Run it

Download `bot.bin` from the [latest release](https://github.com/OreoStudios/OreoBot-Discord/releases/latest) into an empty directory, together with `lang.yml` and `config.example.json` from this repository:

```sh
cp config.example.json config.json
chmod +x bot.bin
./bot.bin -config config.json
```

Before starting it, open `config.json` and set `discord.token` near the top of the file. Set `discord.guild_id` if you want application commands registered to one server while configuring the bot.

OreoBot registers its Discord application commands when it starts. Invite the bot with the `bot` and `applications.commands` scopes, and grant the Discord permissions needed by the features you enable. Enable the required privileged gateway intents in the Discord Developer Portal for features that need them.

Options: `-cleanup` removes the commands on shutdown, `-restart <minutes>` ends the bot with exit code 2 after that time, and `-backup <dir>` and `-restore <dir>` copy its data (see [`owlang/README.md`](owlang/README.md)).

### Docker

```sh
docker build -t oreobot -f owlang/Dockerfile .
docker run -v "$PWD/bot:/bot" oreobot
```

`./bot` holds `config.json`, `lang.yml` and `data/`, and must be writable for user 1000. The image includes FFmpeg and yt-dlp.

### Build it yourself

Only `bot.bin`, also on Windows (needs Docker):

```sh
docker build --target file -o . -f owlang/Dockerfile .
```

For development on Debian 13, install the packages in `owlang/packages.txt`; then `owlang/build.sh` writes `owlang/out/oreobot`. A JDK is used to compile, never to run.

## Configuration

`config.example.json` documents the available settings. Copy it to `config.json`, then fill in the settings for your server and integrations. The Discord token is configured at `discord.token`. The bot exits with an error if the token is missing.

The `enabled` flags control optional features. For example, set `music.enabled` to `true` to enable music commands, or `minecraft.enabled` to `true` to enable Minecraft commands. See `config.example.json` for the full set of options. GitHub notifications need `github.webhook_secret`, the same value as in the webhook on GitHub.

Keep real bot tokens, API keys, webhook secrets, payment credentials, and database credentials private. Do not commit live credentials to a public repository; use private deployment configuration and rotate any credential that has been exposed.

### OEssentials

Set `minecraft.oessentials` to `true`, and in `chat_bridge` set `enabled`, `channel_id` and one of these:

- **RabbitMQ:** `rabbitmq_uri`, the same server as in the plugin.
- **WebSocket:** `websocket_port`, a free port that the Minecraft servers can reach, and `websocket_token`, any text of at least 16 characters. The plugin gets the same token and `ws://<address of the bot>:<port>`. Outside your own network, put a reverse proxy with TLS in front and use `wss://`. Players then link their account with `/mc link` in Discord and `/discord link <code>` in the game, without a shared MongoDB.

`events` posts joins, quits, deaths and advancements, in `events_channel_id` or else in the chat channel. Without `mc_channel_id`, only game channels that every player can read are posted.

## Pterodactyl

Two egg definitions are included in `Eggs pterodactyle/`:

- [`egg-oreo-bot-discord.json`](Eggs pterodactyle/egg-oreo-bot-discord.json) downloads `bot.bin` from the latest GitHub release. It downloads `config.json` and `lang.yml` from the repository during installation.
- [`egg-oreo-bot-local-binary.json`](Eggs pterodactyle/egg-oreo-bot-local-binary.json) runs a `bot.bin` you upload to the server. It still downloads `config.json` and `lang.yml` from the repository.

For the local-binary egg, upload the Linux amd64 `bot.bin` to the server’s root directory before starting the server. For either egg, configure `config.json` with your bot token and server settings after installation.

The eggs wait for the line `bot is running` before they show the server as started.

## Releases

Pushing a tag such as `v3.0.0` builds `bot.bin`, plays a part of the tests against it and publishes it. Servers with the first egg download the latest release each time they start, so a release reaches them at their next restart.

## Tests

`owlang/tests/run.sh` plays recorded Discord events to the bot and compares every request, file and database row with what the Go bot did. CI does this with AddressSanitizer, UndefinedBehaviorSanitizer and ThreadSanitizer. See [`owlang/tests/README.md`](owlang/tests/README.md).

## Language files

`lang.yml` contains the default bot messages. Keep it beside the executable when running OreoBot, or in the working directory used to start it.

## Contributing

Place a feature in the module that owns it, and add a scenario in `owlang/tests/parity/` that shows what it does. Read [`ARCHITECTURE.md`](ARCHITECTURE.md) first.

## Links

- [OreoBot repository](https://github.com/OreoStudios/OreoBot-Discord)
- [OWCord](https://github.com/OW-Programing-Language/OWCord) and [OWLang](https://github.com/OW-Programing-Language/ow-lang)
- [OreoBot wiki](oreobot-wiki.html)
