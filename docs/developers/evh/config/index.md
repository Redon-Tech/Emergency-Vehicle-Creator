---
title: Reading Configuration Files
authors:
  - Metolix
---

??? warning "Documentation is a Work in Progress"
    This documentation is a work in progress and may be missing information or contain errors.
    If you need help please contact us on our [Discord server](https://redon.tech/discord)!

    If you know about this topic and want to help us, please consider contributing to this page on [GitHub](https://github.com/Redon-Tech/Emergency-Vehicle-Creator).

EVC stores the vehicle configuration in ModuleScripts used by EVH.

The main configuration files are:

- `functions.luau`
- `sirens.luau`
- `handlerConfiguration.luau`

They are inside the vehicle's EVH configuration.

The files return Luau tables. EVH reads these tables when the vehicle loads.

## Functions

The functions configuration contains:

- function name
- function weight
- patterns
- activations

Each pattern contains:

- flashers
- faders
- rotators
- pattern settings, including whether flashers stop at the final row

Activations can be Standard, Default, Override, Conditional, or AG-Event. Their fields depend on the activation type.

## Sirens

The siren configuration contains:

- type
- name
- keybinds
- behavior
- modifiers for normal sirens

See [Siren Configuration](sirens.md) for the exact structure.

## Light settings

The light settings configuration contains:

- version
- colors
- enabled light effects
- part transparency
- light groups

## Important

The generated configuration files contain a warning not to modify them directly. For normal vehicle editing, use EVC and export the changes instead.

Direct changes are for developers who understand how EVH loads the configuration.
