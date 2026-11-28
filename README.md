# Rested Ledger

See rested XP across your WoW Forever characters from one compact LibDataBroker roster. Keep track of who is ready to adventure and who still needs a rest.

- Records actual rested XP snapshots when you play each character.
- Shows inn/world resting status and estimates offline progress and time until full.
- Accounts for the Well Rested talent rank and each character’s resting rate.
- Clearly distinguishes observed values from estimates; characters need a login to be recorded.

## Setup

No parent addon is required. Use a LibDataBroker display such as Bazooka to place the roster on a bar, or use `/rledger`. Each character must log in with this addon enabled before it can contribute a snapshot.

[Source code](https://github.com/bhuddleston42/RestedLedger) · [Report an issue](https://github.com/bhuddleston42/RestedLedger/issues)

## Publishing

Push a stable annotated version tag matching the TOC, such as `v1.0.4`, to publish. GitHub Actions validates the source and packages a GitHub release; the connected CurseForge native packager handles the CurseForge Release file through its push webhook. No CurseForge publishing token belongs in this repository or its Actions secrets.

## Feedback

[Report an issue](https://github.com/bhuddleston42/RestedLedger/issues) with the addon version, expected behavior and Lua error if available.

## Testing

Release packaging and Lua syntax are checked automatically. Included regression tests use simulated game APIs. Real gameplay and combinations of third-party addons can expose additional issues; please report them.
