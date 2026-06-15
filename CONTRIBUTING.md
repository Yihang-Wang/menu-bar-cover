# Contributing

Thanks for considering a contribution.

## Project scope

Menu Bar Cover is a local visual overlay for cleaning up the user's own menu bar and optional subtitle area.

Good-fit contributions:

- better menu-bar cover positioning;
- better color presets;
- multi-display support;
- preset management;
- accessibility of controls;
- packaging and notarization improvements;
- documentation and translations.

Out of scope:

- disabling macOS privacy indicators;
- bypassing system permissions;
- recording or inspecting screen contents;
- collecting analytics;
- network-based tracking;
- stealth behavior.

## Development

Build locally:

```sh
./build.sh
```

Create release assets:

```sh
./scripts/package-release.sh 0.1.0
```

Please keep the app local-first and permission-light.
