# How to peripherals

Each device under [`targets/peripherals/`](../targets/peripherals/) keeps its settings in the repo. The mouse and the Dilemma Max take them over USB; the Glove80 takes them as firmware.

## G502

> [!NOTE]
> The host needs [`ratbagd.nix`](../modules/nixos/services/ratbagd.nix).

```sh
just peripherals::apply g502
just peripherals::apply g502-x
```

Writes both profiles from the [g502 base](../bases/peripherals/g502.nix) with [ratbagctl](https://github.com/libratbag/libratbag) and leaves profile 0 active.

## Glove80

```sh
just peripherals::build glove80
```

Prints a store path that holds `glove80.uf2`, built from [`glove80.keymap`](../targets/peripherals/glove80/glove80.keymap) and [`glove80.conf`](../targets/peripherals/glove80/glove80.conf). Flash it to both halves, right half first, as in MoErgo's [firmware guide](https://docs.moergo.com/glove80-user-guide/customizing-key-layout/). After a change of firmware release, do a [configuration factory reset](https://docs.moergo.com/glove80-user-guide/troubleshooting/) on both halves.

## Dilemma Max

> [!NOTE]
> The host needs the VIA udev rules from [`vial.nix`](../modules/nixos/hardware/vial.nix).

```sh
just peripherals::apply dilemma-max
```

Writes [`layout.json`](../targets/peripherals/dilemma-max/layout.json) into what the keyboard stores for [VIA](https://www.caniusevia.com); nothing is flashed. Each half stores its own copy, so plug in one half and apply, then the other.
