# arest

`arest` is a macOS terminal helper for the [AltStore REST API](https://api.altstore.io). It guides you through registering a Developer ID, checking an Alternative Distribution Package (ADP), processing an ADP, and federating an AltStore source.

## Requirements

- macOS 13 or later
- Swift 5.9 or later (included with current Xcode or Command Line Tools)
- A notarized ADP ID for the ADP actions

## Install

Build a release executable for Apple Silicon macOS:

```sh
swift build -c release --arch arm64
install -m 755 .build/arm64-apple-macosx/release/arest /usr/local/bin/arest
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
