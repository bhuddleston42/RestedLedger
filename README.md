# Rested Ledger

Track rested XP and time until full across your WoW Forever characters.

For **World of Warcraft: Forever** (interface 16001).

- Actual login snapshots plus clearly marked offline estimates.
- Resting location, Well Rested talent rank and per-character resting rate.
- Compact LibDataBroker roster with detailed tooltips.

## Requirements

No required addon dependencies.

Optional integrations: Broker_Everything.

A LibDataBroker display such as Bazooka is needed to show broker controls.

## Controls

/rledger

## Installation

Install through CurseForge or extract the ZIP into your Forever Interface/AddOns folder. Keep the packaged folder name `ForeverRested_LDB` unchanged; this also preserves existing saved settings. Enable the listed dependencies.

## Publishing

Push a stable annotated version tag matching the TOC, such as `v1.0.4`, to publish. GitHub Actions validates the source and packages a GitHub release; the connected CurseForge native packager handles the CurseForge Release file through its push webhook. No CurseForge publishing token belongs in this repository or its Actions secrets.

## Feedback

[Report an issue](https://github.com/bhuddleston42/RestedLedger/issues) with the addon version, expected behavior and Lua error if available.

## Testing

Release packaging and Lua syntax are checked automatically. Included regression tests use simulated game APIs. Real gameplay and combinations of third-party addons can expose additional issues; please report them.
