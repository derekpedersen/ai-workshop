# ub-mode reference

This package installs the upstream `ub-mode` agent skill. It is an opt-in engineering practice skill, not a workshop-wide instruction or a local machine tool installer.

## Upstream source

- [unclebob/ub-mode](https://github.com/unclebob/ub-mode)

The upstream repository provides a single `ub-mode` skill. The installer uses the Skills CLI to install it into the supported agent skill directories.

## Install

Install the skill for detected agents:

```bash
./install.sh --all
```

Or use the workshop root installer and select an assistant wrapper:

```bash
../../install.sh --source external --package ub-mode --wrapper claude --all
```

The install script also accepts the Skills CLI's specific-skill arguments, for example:

```bash
./install.sh --skill ub-mode
```

## Wrappers

The scripts in `wrappers/` are thin entry points that delegate to this package's `install.sh`.