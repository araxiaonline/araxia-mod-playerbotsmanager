# Araxia Playerbots Manager

WotLK 3.3.5a client addon for managing / inspecting **mod-playerbots** on Araxia opendev.

**Source of truth:** this repo. Sync into game `Interface/AddOns/`.

Related stories in [AraxiaClientWotLK](https://github.com/araxiaonline/AraxiaClientWotLK): 3.1 · 3.2 · 4.4 · 4.5.

## Prototype (0.4)

Right-click a **party / raid / player** unit → **Playerbot**:

| Menu | Action |
|---|---|
| **Character** | Stock **Inspect** UI |
| **Bags** | Worn paperdoll (3D model + slots) + backpack grid; bot dropdown; click equip or drag-move (checkbox) via Araxia RPC |
| **Follow** / **Stay** / **Attack** / **Grind** / **Flee** | Whisper that command |

Bags UI needs client `araxia_rpc` + server `mod-araxia-rpc`. Layout is provisional.

## Sync

```bash
./scripts/sync-to-client.sh
```

Then `/reload` WowClient.
