# Parity tests

Each directory in `parity/` is one scenario. The harness plays it against the
original Go bot and against the OWLang bot, then compares every request they
sent (Discord and any other API), the JSON files in `data/` and the SQLite
tables. Reads (`GET`) change nothing and are not compared.

- `config.json`: the bot's configuration
- `files/`: optional files placed next to the bot (for example `data/guilds/<id>.json`)
- `script.txt`: the steps; `script2.txt` runs after a restart with the same data

Script verbs:

| Verb | Meaning |
| --- | --- |
| `slash name[.sub] {"option": value}` | a slash command; `{"user":"<id>"}`, `{"channel":"<id>"}` and `{"role":"<id>"}` values are resolved objects |
| `typing name[.sub] {...}` | autocomplete; the field being typed is `{"typing":"text"}` |
| `button <custom_id>`, `select <custom_id> ["v"]`, `modal <custom_id> {"field":"text"}` | components and modals |
| `message <author id> <text>` | a chat message (`\n` for line breaks) |
| `event <NAME> {json}` | any gateway event |
| `request <METHOD> <url> {"headers":"A: b","body":"..."}` | calls a web server of the bot and records its answer |
| `answer <METHOD> <path> <status> {json}` | what the mock API answers from now on; `once` for the next request only. Discord paths have no `/api/vN`; other hosts are part of the path: `POST api.stripe.com/v1/...` |
| `member {json}`, `channel <id>` | who acts, and where |
| `let name value`, `capture name <pattern>` | variables, used as `${name}`; capture takes group 1 from the newest matching request |
| `commands` | on the first line: compare the registered slash commands too |
| `scrub <pattern>` | text both bots make up for themselves, such as random ids |
| `file <path> <text>` | writes a file in the bot's directory |
| `wait <ms>`, `reconnect` | let time pass; drop the gateway connection |

Run `run.sh` as root in a throwaway Debian container with `packages.txt` and
`socat` installed. `expected/` holds what the Go bot did; CI compares with that
and needs no Go. `RECORD=<Go bot> run.sh ...` records it again.
`cli.sh <oreobot>` checks the options, exit codes and shutdown.

Only requests that differ are printed. `steps n, requests n, differences 0` and
`data differences 0` mean the bots behaved the same.
