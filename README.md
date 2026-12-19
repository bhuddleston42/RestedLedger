# Rested Ledger

See rested XP across your WoW Forever characters from one compact LibDataBroker roster. Keep track of who is ready to adventure and who still needs a rest.

![Each character has a row showing rested XP, logout location, and time until fully rested](assets/rested-xp-by-character.png)

- Records actual rested XP snapshots when you play each character.
- Shows inn/world resting status and estimates offline progress and time until full.
- Accounts for the Well Rested talent rank and each character’s resting rate.
- Clearly distinguishes observed values from estimates; characters need a login to be recorded.

## Named settings profiles

Open **Profiles** to save display preferences. Each character starts with a separate profile. Choose a profile under **Current profile** to share future edits. **Copy from** replaces the active settings once. Use **Save as** first if you want a separate copy. Switching profiles takes effect in game.

Display preferences only. Rested XP, ranks and character history stay separate.

## Setup

No parent addon is required. Open the roster without a bar using `/rledger`. Each character must log in with this addon enabled before it can contribute a snapshot.

## What's a broker?

A broker is a small icon or live readout from an addon. Choose **Rested Ledger** to check rested XP across your characters.

- **Ellesmere UI** — In Data Bars, add a **Broker Plugin** block and choose the source.
- **Daylight** — Pick the broker for a **Data Texts** slot in the Info Panel.
- **Standalone bars** — Try [Broker Steward](https://github.com/bhuddleston42/BrokerWarden), Titan Panel or Bazooka. One display is enough.

## UI support

The **Profiles** window automatically matches **Daylight**, **Ellesmere UI** or **ForeverForge UI**. With the standard **Blizzard UI**, it uses Blizzard controls. Your broker bar controls how the rested XP readout looks.

[Source code](https://github.com/bhuddleston42/RestedLedger) · [Report an issue](https://github.com/bhuddleston42/RestedLedger/issues)

## Publishing

Push a stable annotated version tag matching the TOC, such as `v1.0.4`, to publish. GitHub Actions validates the source and packages a GitHub release; the connected CurseForge native packager handles the CurseForge Release file through its push webhook. No CurseForge publishing token belongs in this repository or its Actions secrets.

## Feedback

[Report an issue](https://github.com/bhuddleston42/RestedLedger/issues) with the addon version, expected behavior and Lua error if available.

## Testing

Release packaging and Lua syntax are checked automatically. Included regression tests use simulated game APIs. Real gameplay and combinations of third-party addons can expose additional issues; please report them.
