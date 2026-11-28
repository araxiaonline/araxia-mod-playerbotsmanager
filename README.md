# Araxia Playerbots Manager

WotLK 3.3.5a client addon for managing / inspecting **mod-playerbots** on Araxia opendev.

**Source of truth:** this repo. Sync into game `Interface/AddOns/` (do not treat the game tree as canonical).

Related stories in [AraxiaClientWotLK](https://github.com/araxiaonline/AraxiaClientWotLK): 3.1 Character/Inspect · 3.2 chat controls · 4.4 Bags RPC UI.

## Prototype (0.3)

Right-click a **party / raid / player** unit → **Playerbot**:

| Menu | Action |
|---|---|
| **Character** | Stock **Inspect** UI |
| **Bags** | RPC bag list; click bag item to equip, worn (`[E]`) to unequip (needs `araxia_rpc` + `mod-araxia-rpc`) |
| **Follow** / **Stay** / **Attack** / **Grind** / **Flee** | Whisper that command |

## Sync

```bash
./scripts/sync-to-client.sh
```

Then `/reload` WowClient.
