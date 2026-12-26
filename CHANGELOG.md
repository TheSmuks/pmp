# Changelog

All notable changes to pmp are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [v0.6.1] - 2026-12-26

### Changed
- The README has a working install URL, a quick start that runs, and only commands that were checked against v0.6.0.

### Fixed
- `pmp install` no longer fails with "failed to extract archive" on versions that GitHub has not sent recently. GitHub cuts such an archive when it is asked with HTTP/1.0, as Pike does; pmp now asks with HTTP/1.1. A download that stops in the middle for another reason is fetched again.
- The `pmp-dev` agent skill has the header tools need to find it, lists every module, and no longer says `module.pmod` re-exports them.

## [v0.6.0] - 2026-12-08
### Added
feat(repo): upgraded ai-project-template from v0.2.0 to v0.6.0 — adds branch-cleanup.yml
  CI workflow, OMP skills (merge-to-main, cut-release, template-guide, setup), OMP rules
  (no-placeholders, changelog-required, conventional-commits), pre/post hooks (protect-main,
  template-compliance-hint), template-audit tool, and agent/docs guides
feat(repo): pmp practices what it preaches — pike.json now has proper name ("pmp"), version ("0.5.0"), and description; pike.lock is committed to git (removed from .gitignore) for CI reproducibility; CI now uses --frozen-lockfile; OMP rules added to enforce these invariants going forward
feat(cli): `pmp outdated --json` — machine-readable JSON output for tooling and CI integration; exits 1 if any dependencies are outdated, 0 if all up to date
feat(ci): reusable GitHub Actions workflow `.github/workflows/dep-update.yml` — any Pike project can opt-in to automatic dependency update PRs via `uses: TheSmuks/pmp/.github/workflows/dep-update.yml@main`

### Changed
docs(readme): restructured README to Bun-style layout — key info up top, quick-links index, detailed sections below fold

### Fixed
fix(install): a tag changed in pike.json is installed — `pmp install` compared pike.json with pike.lock by name and source only, so moving `pike_introspect` from `#v0.2.0` to `#v1.0.0` printed "installing from ./pike.lock (up to date)" and kept v0.2.0 (#52); a pinned tag that pike.lock does not record now makes the lockfile stale, `pmp install` re-resolves, and `--frozen-lockfile` refuses
fix(install): a module is resolved once per run, and a project's own dependency wins over a transitive request for it — previously a package asking for an older version of a direct dependency (pike-introspect v0.2.0 → PUnit v1.0.0) made `pmp install` write that module into pike.lock twice, and made `pmp update` replace the direct version with the transitive one; replaying a lockfile that lists a module twice now keeps the first line, and `write_lockfile` refuses duplicate names
fix(ci): changelog-check pinned `dangoslen/changelog-enforcer@v4`, a tag that does not exist, so the job failed on every PR before running; it now pins v3.7.0. docs-check failed on main because AGENTS.md and ARCHITECTURE.md quoted stale counts (source ~4984 lines vs 5096 actual, 230 shell tests vs 242); the counts are updated.
fix(ci): dep-update.yml install step uses `curl -LsSf <url> | sh` instead of `sh <url>` — `sh` cannot fetch URLs, causing `pmp: command not found` in downstream steps
fix(install): lockfile replay path (`pmp install --frozen-lockfile`) now resolves the package's
  actual module name from pike.json before creating symlinks — previously it used the
  dependency key name directly, causing `import PUnit` to fail when the package's pike.json
  declared name "PUnit" but the lockfile key was "punit-tests"
fix(install): `pmp install` now resolves modules in Cargo-style `src/` layout — packages with `src/PackageName.pmod/module.pmod` are correctly detected and symlinked. Also supports `"module_path"` field in pike.json for explicit declaration (equivalent to Cargo's `[lib] path`). Fixes broken imports for packages like pike-introspect that use non-root layout. Backward compatible with existing flat and nested layouts.

