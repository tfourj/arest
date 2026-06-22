# arest

`arest` is a macOS Bash helper for the [AltStore REST API](https://api.altstore.io). Run `./arest` from the repository root. Its supporting code is organized under `src/lib` into UI, API, history, settings, and action modules.

## Requirements

- macOS with Bash, `curl`, and `open` (included with macOS)
- Python 3 (`python3`), used to format API responses
- A notarized ADP ID for the ADP actions

## Install

Install to `~/.local/bin`:

```sh
./install.sh
```

The installer detects your login shell and adds the install directory to its startup file: `.zprofile` for zsh, `.bash_profile` for Bash, `config.fish` for Fish, and `.profile` for other shells. Restart the terminal after installation, or run the command printed by the installer. To install to a different directory, pass it as the first argument:

```sh
./install.sh /usr/local/bin
```

## Use

Launch the interactive helper:

```sh
arest
```

The interactive menu uses a native terminal UI with a blue boxed layout. Use the ↑ and ↓ arrow keys to move, then press Return to select; number keys and `q` also work. It prompts for the required values, prints the API response, and pauses before returning to the menu after each successful action. ADP processing and other successful requests show a confirmation message. When an ADP has finished processing, `arest` shows its `downloadURL` and can open it in your default browser.

## ADP history and settings

Successfully checked ADP IDs are saved locally in `~/.config/arest/adp-history` with the time they were saved. Selecting **Check or download ADP** or **Process ADP** lets you choose a saved ID by number or enter a new one. The **ADP history** menu item displays saved IDs with their saved time, for example `xxxxx.xxxxx.xxx.xx [13:25 31.12.2005]`.

The default history contains five IDs. Under **Settings**, you can set a limit from 1 to 50 or clear the history.

The same actions are available as commands for scripts:

```sh
arest register "YOUR_DEVELOPER_ID" "you@example.com"
arest get-adp "YOUR_ADP_ID"
arest process-adp "YOUR_ADP_ID"
arest federate "https://example.com/source.json"
```

Run `arest --help` to display the command reference. Use `arest version` to show the installed version.

## Updates

`arest` can replace itself from an HTTPS URL that points directly to the published `arest` script. Configure and run the first update with:

```sh
arest update "https://raw.githubusercontent.com/OWNER/REPOSITORY/main/arest"
```

The update URL is saved in `~/.config/arest/update-url`. Future updates need only:

```sh
arest update
```

The updater downloads to a temporary file, checks that it is an `arest` Bash release with a version number, then atomically replaces the installed executable. Only configure an update URL you trust.
