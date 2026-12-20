# OreoBot in OWLang

The bot as one native program. It reads the same `config.json`, `lang.yml` and
`data/` directory as the Go bot and writes them in the same format.

    oreobot [-config file] [-cleanup] [-restart minutes]
    oreobot [-config file] -backup <dir>
    oreobot [-config file] -restore <dir>

Run it in the directory that holds `data/`.

## Backups

    ./oreobot -backup /var/backups/oreobot

This makes a new directory such as `/var/backups/oreobot/oreobot-20260131-040000`
and prints its name. It holds:

- `data/`: every file of `data/`
- `database.sqlite`: the SQLite database, only if `database.sqlite.path` is outside `data/`
- `backup.json`: the time, and the size and SHA-256 of every file

The bot may keep running: JSON files are always complete, and the database is
copied through SQLite. Existing backups are never changed or removed, so delete
old ones yourself. `config.json` is not included because it holds the bot token.
The backup directory must be outside `data/`. A directory whose name ends in
`.partial` was interrupted and is not a backup. Files in a backup are readable
only by the user who made it, as they can contain addresses and invoices.

## Going back

Stop the bot first. A running bot would overwrite the restored files.

    ./oreobot -restore /var/backups/oreobot/oreobot-20260131-040000

1. The whole backup is checked. If a file is missing or was changed, nothing happens.
2. The current data is backed up next to it. The last line of the output names that copy.
3. The files are put back, and files that the backup does not have are removed
   from `data/`.

To undo a restore, restore the copy from step 2. If a restore is interrupted,
run it again. A database that is kept outside `data/` goes to the place
`config.json` names now.

The exit code is 0 when it worked, 1 when it did not, and 2 for a wrong option.

## Files the bot could not read

If a file in `data/` is not valid JSON, the bot renames it to
`<name>.unreadable-<time>`, logs an error and starts a new one. Nothing is
overwritten.

Tests: see [tests/README.md](tests/README.md).
