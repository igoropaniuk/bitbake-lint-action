# Bitbake Lint Action

GitHub Action for linting bitbake recipes using [oelint-adv](https://github.com/priv-kweihmann/oelint-adv).

Findings appear as inline annotations on pull request diffs.

## Quick Start

```yaml
name: Bitbake Lint
on: [push, pull_request]

jobs:
  lint:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: qualcomm-linux/bitbake-lint-action@v1
```

This lints all `.bb`, `.bbappend`, `.bbclass`, `.inc`, and
`.conf` files in the repository using default settings.

## Inputs

| Input | Description | Default |
|-------|-------------|---------|
| `files` | Space-separated files or directories to lint | `.` |
| `diff_only` | Only lint files changed in the PR diff | `false` |
| `suppress` | Space-separated rule IDs to suppress | |
| `rulefile` | Path to a rulefile JSON for rule/severity overrides | |
| `hide` | Hide messages of a severity: `info`, `warning`, or `error` | |
| `mode` | Testing level: `fast` or `all` | `fast` |
| `release` | Yocto release to lint against | |
| `fix` | Auto-fix issues (`true`/`false`) | `false` |
| `exit_zero` | Always return success on lint errors | `false` |
| `addrules` | Space-separated additional rulesets (e.g. `jetm`) | |
| `customrules` | Space-separated directories with custom rulesets | |
| `constantmods` | Space-separated constant DB mods (prefix `+`/`-`) | |
| `extra_layer` | Space-separated 3rd-party layer names | |
| `output` | File path to write findings to | stderr |
| `messageformat` | Custom output format | |

## Examples

### Lint only changed files in a PR

Only lint bitbake files touched by the pull request.
Requires `fetch-depth: 0` so the base branch is available
for the diff:

```yaml
name: Bitbake Lint
on: pull_request

jobs:
  lint:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
        with:
          fetch-depth: 0

      - uses: qualcomm-linux/bitbake-lint-action@v1
        with:
          diff_only: 'true'
```

### Lint specific directories

```yaml
- uses: qualcomm-linux/bitbake-lint-action@v1
  with:
    files: 'meta-mylayer/recipes-core meta-mylayer/recipes-bsp'
```

### Suppress specific rules

```yaml
- uses: qualcomm-linux/bitbake-lint-action@v1
  with:
    suppress: 'oelint.var.mandatoryvar oelint.var.suggestedvar'
```

### Use a rulefile

Create a `.oelint-rules.json` in your repository:

```json
{
    "oelint.var.mandatoryvar.AUTHOR": "",
    "oelint.var.mandatoryvar.BUGTRACKER": "info",
    "oelint.file.patchsignedoff": "warning",
    "oelint.var.suggestedvar.CVE_PRODUCT": ""
}
```

```yaml
- uses: qualcomm-linux/bitbake-lint-action@v1
  with:
    rulefile: '.oelint-rules.json'
```

### Lint against a specific Yocto release

```yaml
- uses: qualcomm-linux/bitbake-lint-action@v1
  with:
    release: 'kirkstone'
```

### Hide info-level messages

```yaml
- uses: qualcomm-linux/bitbake-lint-action@v1
  with:
    hide: 'info'
```

### Non-blocking lint (always pass)

Useful for advisory checks that should not block merges:

```yaml
- uses: qualcomm-linux/bitbake-lint-action@v1
  with:
    exit_zero: 'true'
```

### Auto-fix and commit

```yaml
- uses: qualcomm-linux/bitbake-lint-action@v1
  with:
    fix: 'true'

- uses: stefanzweifel/git-auto-commit-action@v5
  with:
    commit_message: 'style: auto-fix bitbake lint issues'
```

### Full CI example with multiple layers

```yaml
name: Bitbake Lint
on:
  pull_request:
    paths:
      - '**.bb'
      - '**.bbappend'
      - '**.bbclass'
      - '**.inc'
      - '**.conf'

jobs:
  lint:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - uses: qualcomm-linux/bitbake-lint-action@v1
        with:
          files: 'meta-mylayer'
          release: 'scarthgap'
          rulefile: '.oelint-rules.json'
          hide: 'info'
```

## Configuration file

oelint-adv also supports a `.oelint.cfg` configuration file
in the repository root. If present, it is picked up automatically.
See the [oelint-adv docs][1] for details.

[1]: https://github.com/priv-kweihmann/oelint-adv#configuration-file

## Inline suppression

Suppress specific rules for a single line in your recipe:

```bitbake
# nooelint: oelint.var.mandatoryvar.HOMEPAGE
HOMEPAGE = ""
```

## License

BSD 3-Clause
