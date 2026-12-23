# Parity tests

Each directory in `parity/` is one scenario. The harness plays it against the
original Go bot and against the OWLang bot, then compares every request they
sent (Discord and any other API), the JSON files in `data/` and the SQLite
tables. Reads (`GET`) change nothing and are not compared.

Empty, `null`, `false` and `0` members do not count, except in a `PATCH`. In a
message edit they count only at the top level, and the `ID` and `Channel` members
that discordgo adds by mistake are ignored.

`support_test.ow` is a unit test for tickets and commissions: simultaneous clicks,
overflow categories and texts.

- `config.json`: the bot's configuration
- `files/`: optional files placed next to the bot (for example `data/guilds/<id>.json`)
- `script.txt`: the steps; `script2.txt` runs after a restart with the same data

- `setup.sh`: optional, starts servers before each bot (RabbitMQ, MongoDB)

Script verbs:

| Verb | Meaning |
| --- | --- |
| `slash name[.sub] {"option": value}` | a slash command; `{"user":"<id>"}`, `{"channel":"<id>"}` and `{"role":"<id>"}` values are resolved objects |
| `typing name[.sub] {...}` | autocomplete; the field being typed is `{"typing":"text"}` |
| `button <custom_id>`, `select <custom_id> ["v"]`, `modal <custom_id> {"field":"text"}` | components and modals |
| `message <author id> <text>` | a chat message (`\n` for line breaks) |
| `event <NAME> {json}` | any gateway event |
| `request <METHOD> <url> {"headers":"A: b","body":"..."}` | calls a web server of the bot and records its answer. `"stripe":"<secret>"` or `"coinbase":"<secret>"` signs the body as that gateway does; `"age":<seconds>` backdates a Stripe signature; `"times":<n>` sends it n times at once |
| `answer <METHOD> <path> <status> {json}` | what the mock API answers from now on; `once` for the next request only. Answers at the top of a script are there before the bot starts. Discord paths have no `/api/vN`; other hosts are part of the path: `POST api.stripe.com/v1/...` |
| `member {json}`, `channel <id>` | who acts, and where |
| `let name value`, `capture name <pattern>` | variables, used as `${name}`; capture takes group 1 from the newest matching request |
| `commands` | on the first line: compare the registered slash commands too |
| `scrub <pattern>` | text both bots make up for themselves, such as random ids |
| `file <path> <text>` | writes a file in the bot's directory |
| `expect <pattern>` | the next step lasts until a request matches (at most 60 s) |
| `music tone <path> <hertz> <seconds>` | serves a tone at `http://127.0.0.1:8099<path>` |
| `music voice {"dave":1,"modes":["..."],"refuse":4006,"silent":true}` | how the mock voice server behaves from now on |
| `music drop <code>`, `music server`, `music move <channel>`, `music kick` | the voice server closes the connection, the call moves to another server, someone moves or disconnects the bot |
| `music commit`, `music epoch`, `music downgrade` | changes of the end-to-end encrypted group |
| `music audio`, `music heard` | waits for the end of the audio and checks that it is exactly what ffmpeg makes of the same songs on this machine (`ffmpeg.sh`); records only whether there was any |
| `music length <least> <most>`, `music now` | waits for the end of the audio and checks its length in seconds, with the filters ffmpeg was given; records whether there is sound at this moment |
| `music cut <path> <percent>` | serves only the beginning of a tone from now on, or all of it again (100) |
| `music lavalink up`, `down`, `drop`, `forget`, `noresume`, `end <reason>` | the mock Lavalink server on port 2333; `answer GET lavalink/loadtracks 200 {...}` and `answer PATCH lavalink/player ...` (or `lavalink/track`) set its answers |
| `shutdown` | stops the bot with SIGTERM, to record what it does then; the last step |
| `before <line>` | does a line before the bot connects, for servers it needs at its start |
| `rcon up <password>`, `rcon down`, `rcon answer <command> => <text>` | a Minecraft server on port 25599 that logs its commands; the password `mute` hangs up on logins. An answer may start with `@close` or `@half` (hang up once), `@wait` (say WAIT once), `@garbage`, `@silent` or be `@repeat <n> <text>`. The bots' end markers for long answers are not logged |
| `chat watch`, `chat send a;;{text}` (`server answer chat <question> => <json>` answers over RabbitMQ) | logs what a bot publishes to `chat_sync` on the local RabbitMQ server; sends to it, with texts in braces as base64 |
| `server up <name> <token>`, `server down <name>`, `server send <name> a;;{text}`, `server answer <name> <question> => <json>` | a Minecraft server with OEssentials that connects to the WebSocket of the chat bridge on port 25600; logs what it receives |
| `relay up <port> <target>`, `relay down <port>` | forwards a local port; going down cuts its connections |
| `mongo insert <collection> {json}`, `mongo show <collection>`, `mongo indexes <collection>`, `mongo drop` | the database `parity` of the local MongoDB server |
| `wait <ms>`, `reconnect` | let time pass; drop the gateway connection |

Run `run.sh` as root in a throwaway Debian container with `packages.txt`,
`socat` and `ffmpeg` installed. `expected/` holds what the Go bot did; CI compares with that
and needs no Go. `RECORD=<Go bot> run.sh ...` records it again.
`minecraft_websocket`, `minecraft_oessentials`, `minecraft_socket_links`,
`minecraft_socket_mongo`, `music_engine`, `music_engine_places` and
`music_lavalink_engine` show features the Go bot never had; their
`expected/` was recorded with this bot and read by hand.
The Go bot is commit `888cbf7`, built with `CGO_ENABLED=0 go build .`

`bench.sh` measures answer times, processor time and memory under load, for any of the two.
`cli.sh <oreobot>` checks the options, exit codes and shutdown.

`storage_sqlite` and `storage_files` start from data that the Go bot wrote
(`files/data`), once per database driver. `storage_test.ow` next to this file
uses the same data for what a script cannot show: unknown keys, crashes while
saving, backups, and how giveaway winners are chosen.

Where the OWLang bot differs on purpose, `deliberate.txt` in the scenario lists
every difference word for word and `../../PARITY.md` says why. `ACCEPT=1 run.sh`
writes it; read the change before you commit it.

Only requests that differ are printed. `steps n, requests n, differences 0` and
`data differences 0` mean the bots behaved the same.
