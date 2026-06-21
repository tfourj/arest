# arest

`arest` is a dependency-free macOS Bash helper for the [AltStore REST API](https://api.altstore.io). It guides you through registering a Developer ID, checking an Alternative Distribution Package (ADP), processing an ADP, and federating an AltStore source.

## Requirements

- macOS with Bash, `curl`, and `open` (included with macOS)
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

The menu prompts for the required values and prints the API response. When an ADP has finished processing, `arest` shows its `downloadURL` and can open it in your default browser.

The same actions are available as commands for scripts:

```sh
arest register "YOUR_DEVELOPER_ID" "you@example.com"
arest get-adp "YOUR_ADP_ID"
arest process-adp "YOUR_ADP_ID"
arest federate "https://example.com/source.json"
```

Run `arest --help` to display the command reference.
