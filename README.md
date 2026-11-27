# Araxia Playerbots Manager

WotLK 3.3.5a client addon for managing / inspecting **mod-playerbots** on Araxia opendev.

**Source of truth:** this repo. Copy into the game’s `Interface/AddOns/` (do not treat the game tree as canonical).

Related client story: [AraxiaClientWotLK `3.1.playerbots-party-inspect-sheet`](https://github.com/araxiaonline/AraxiaClientWotLK/blob/araxia-main/docs/araxia/stories/3.1.playerbots-party-inspect-sheet.md).

## Prototype (0.1) — story 3.1

Right-click a **party / raid / player** unit → **Playerbot** → **Character** → stock **Inspect** UI for that unit (Blizzard sheet for another player, not `CharacterFrame`).

## Sync

From this repo:

```bash
./scripts/sync-to-client.sh
# or
./scripts/sync-to-client.sh "/path/to/Interface/AddOns/AraxiaPlayerbotsManager"
```

Pull edits made in-game (if any) back:

```bash
./scripts/sync-from-client.sh
```

Default paths assume this repo sits next to `AraxiaClientWotLK` and Mac `bin/Mac/Interface` is linked to your Araxia install.

Then `/reload` (or restart) WowClient and enable the addon if needed.

## Layout

```
AraxiaPlayerbotsManager/     # addon folder (name must match AddOns dir)
  AraxiaPlayerbotsManager.toc
  AraxiaPlayerbotsManager.lua
scripts/
  sync-to-client.sh
  sync-from-client.sh
```

## Later (not in 0.1)

Chat-driven bot controls, bags/spellbook, `mod-playerbots-araxia` structured messages.
