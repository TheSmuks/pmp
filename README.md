<div align="center">

# pmp

**The package manager for [Pike](https://pike.lysator.liu.se/)** — add modules from GitHub, GitLab or any git server, lock their versions, and run your code with everything on the path.

[![Release](https://img.shields.io/github/v/release/TheSmuks/pmp?label=release&color=0066b8)](https://github.com/TheSmuks/pmp/releases/latest)
[![CI](https://github.com/TheSmuks/pmp/actions/workflows/ci.yml/badge.svg)](https://github.com/TheSmuks/pmp/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-green.svg)](https://github.com/TheSmuks/pmp/blob/main/LICENSE)

[Install](#install) · [Quick start](#quick-start) · [Commands](#commands) · [pike.json](#pikejson-and-pikelock) · [Troubleshooting](#troubleshooting) · [Contributing](./CONTRIBUTING.md)

</div>

---

## What it gives you

- **No registry, no sign-up.** Any git repository with a Pike module is a package.
- **The same versions everywhere.** `pike.lock` records the exact commit of every dependency, including indirect ones.
- **No module path juggling.** `pmp run` starts your script with the right `-M` and `-I` folders.
- **Shared downloads.** Each version is stored once and linked into your projects.
- **Written in Pike.** If you have Pike, git and tar, you have what it needs.

## Install

```bash
curl -LsSf https://raw.githubusercontent.com/TheSmuks/pmp/main/install.sh | sh
export PATH="$HOME/.pmp/bin:$PATH"
```

Add the `export` line to your `~/.bashrc` or `~/.zshrc` to keep it. You need Pike 8.0, `git`, `tar` and `gunzip`.

<details>
<summary><strong>Choose a version or folder, update, uninstall</strong></summary>

Set these variables for the `sh` that runs the installer:

| Variable | Default | What it does |
|---|---|---|
| `PMP_VERSION` | newest | Install a specific tag |
| `PMP_INSTALL_DIR` | `~/.pmp` | Install somewhere else |
| `PMP_MODIFY_PATH` | not set | Set to `1` to let the installer add pmp to your `PATH` |

```bash
curl -LsSf https://raw.githubusercontent.com/TheSmuks/pmp/main/install.sh | PMP_VERSION=v0.6.0 sh
```

To update, run the installer again. To uninstall, delete `~/.pmp`, the downloaded packages in `~/.pike/store`, and the `PATH` line.

</details>

## Quick start

Create a project and add the [PUnit](https://github.com/TheSmuks/punit-tests) test framework:

```bash
mkdir hello && cd hello
pmp init
pmp install github.com/TheSmuks/punit-tests
```

Save this as `hello.pike`:

```pike
int main() {
  write("PUnit %s is ready\n", PUnit.version);
  return 0;
}
```

```bash
pmp run hello.pike
```

```text
PUnit 1.3.0 is ready
```

## Commands

| Command | What it does |
|---|---|
| `pmp init` | Create `pike.json` |
| `pmp install` | Install what `pike.json` and `pike.lock` ask for |
| `pmp install <source>` | Add a dependency; `pmp add` does the same |
| `pmp update <module>` | Move one dependency to its newest version |
| `pmp outdated` | Show which dependencies have a newer version |
| `pmp list` | Show what is installed |
| `pmp remove <name>` | Remove a dependency |
| `pmp run <script>` | Run a script with the project's modules |
| `pmp env` | Create a `pike` command that always uses the project's modules |
| `pmp doctor` | Check your setup |

<details>
<summary><strong>More commands and options</strong></summary>

| Command | What it does |
|---|---|
| `pmp install --frozen-lockfile` | Fail if `pike.lock` is missing or out of date; use this in CI |
| `pmp install --offline` | Use only packages that are already downloaded |
| `pmp install -g <source>` | Install for all projects of the current user |
| `pmp lock` | Write `pike.lock` without installing |
| `pmp resolve` | Print the module and include paths |
| `pmp clean` | Remove `./modules`, keep the downloads |
| `pmp store` | Show the downloaded packages and their size |
| `pmp pmpx <source> [-- args]` | Download a package and run its script without adding it to the project |

Add `--verbose` for more output or `--quiet` for less. `pmp --help` lists everything.

`pmp pmpx` runs the script named by `"bin"` in the package's `pike.json`. Without one it looks for `main.pike`, `cli.pike` or `cmd.pike`, then for a single `.pike` file.

</details>

## Where packages come from

| Source | Example |
|---|---|
| GitHub | `github.com/owner/repo` |
| GitLab | `gitlab.com/owner/repo` |
| Your own git server | `git.example.com/owner/repo` |
| A local folder | `./libs/my-lib` |

Add `#v1.2.0` to ask for a version. In a shell, quote it: `pmp install "github.com/owner/repo#v1.2.0"`. Without a version you get the highest [semantic version](https://semver.org/) tag. Local folders are linked, so your edits show up at once.

For private GitHub repositories, set `GITHUB_TOKEN`.

## `pike.json` and `pike.lock`

`pike.json` says what you want:

```json
{
  "name": "my-project",
  "version": "0.1.0",
  "dependencies": {
    "PUnit": "github.com/TheSmuks/punit-tests#v1.3.0",
    "MyLib": "./libs/my-lib"
  }
}
```

`pike.lock` records what you got: the exact commit and a SHA-256 hash for each package. Commit both files, and your colleagues and CI get the same code.

`pmp install <source>#<version>` keeps the version in `pike.lock` only. To pin it in `pike.json` as well, write it there yourself, as above.

Packages can have dependencies too. When two versions are asked for, your project's own choice wins; otherwise the first one found is used, with a warning.

## Use it with your editor

The [Pike Language Server](https://github.com/TheSmuks/pike-language-server) finds your packages if you point it at them. Run `pmp env`, then set `pike.languageServer.path` in VS Code to the full path of `.pike-env/bin/pike`.

The same environment works in a shell:

```bash
pmp env
. .pike-env/activate   # `pike` now sees the project's modules
pmp_deactivate         # back to normal
```

## Automatic updates on GitHub

This workflow opens a pull request every Monday when a dependency has a new version. Save it as `.github/workflows/dep-update.yml`, and commit your `pike.lock`:

```yaml
name: Update Pike Dependencies
on:
  schedule:
    - cron: '0 6 * * 1'  # Monday 06:00 UTC
  workflow_dispatch:

permissions:
  contents: write
  pull-requests: write

jobs:
  update-deps:
    uses: TheSmuks/pmp/.github/workflows/dep-update.yml@main
```

## Troubleshooting

**`failed to extract archive: … unexpected end of file`** — the download was cut short. Run the command again; it can take a few tries.

**`pmp: command not found`** — add `~/.pmp/bin` to your `PATH`, as shown under [Install](#install).

**`Undefined identifier` for an installed module** — start the script with `pmp run`, or use the environment from `pmp env`.

**Anything else** — run `pmp doctor`, then [open an issue](https://github.com/TheSmuks/pmp/issues).

## Part of the Pike tooling family

| Project | What it does |
|---|---|
| [Pike Language Server](https://github.com/TheSmuks/pike-language-server) | Editor support for Pike in VS Code, Neovim, Helix and other LSP clients |
| [pike-fmt](https://github.com/TheSmuks/pike-fmt) | Code formatter for the command line and CI |
| [tree-sitter-pike](https://github.com/TheSmuks/tree-sitter-pike) | Fast, error-tolerant Pike parser |
| [pmp](https://github.com/TheSmuks/pmp) | Package manager for Pike modules |
| [PUnit](https://github.com/TheSmuks/punit-tests) | Unit-test framework |
| [pike-introspect](https://github.com/TheSmuks/pike-introspect) | Look up modules, classes and functions at runtime |

## Links

[Changelog](./CHANGELOG.md) · [Architecture](./ARCHITECTURE.md) · [Contributing](./CONTRIBUTING.md) · [Security](./SECURITY.md) · [MIT License](./LICENSE)
