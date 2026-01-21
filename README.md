# claude-switch

Switch between multiple Claude Code accounts on macOS.

## Installation

```bash
git clone https://github.com/tysont/claude-switch.git
chmod +x claude-switch/claude-switch
ln -s $(pwd)/claude-switch/claude-switch /usr/local/bin/claude-switch
```

Requires `jq` (`brew install jq`).

## Usage

Save your current logged-in account as a profile:

```bash
claude-switch save personal
```

Log out (`claude /logout`), log in to another account (`claude /login`), then save it:

```bash
claude-switch save work
```

Switch between profiles:

```bash
claude-switch use personal
claude-switch use work
```

Other commands:

```bash
claude-switch list       # List all profiles
claude-switch current    # Show current account
claude-switch delete work  # Delete a profile
```

## How it works

Profiles are stored in `~/.claude-profiles/`. Each profile contains a copy of `~/.claude.json` and the OAuth token from the macOS Keychain. Switching profiles restores both.

## License

MIT
