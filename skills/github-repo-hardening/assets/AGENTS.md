# AGENTS.md — GitHub workflow

## Agent instruction files
- `AGENTS.md` is the single source of truth for agent instructions. Add or change instructions here only.
- Keep it self-contained: write the essential rules inline. `AGENTS.md` has no import syntax, so do not rely on `@file` inside it (only Claude and Gemini expand it); link detailed docs with plain markdown links (`[testing](docs/testing.md)`). No tool-specific syntax in this file.
- `CLAUDE.md`, `GEMINI.md` and `.github/copilot-instructions.md` never duplicate it, they only reference it: `@AGENTS.md` in `CLAUDE.md` and in `GEMINI.md` (the `@` is required; alternatively set `AGENTS.md` as Gemini's context file name), and a plain line in `.github/copilot-instructions.md` ("Follow the instructions in AGENTS.md at the repository root."; Copilot already reads `AGENTS.md`, so no `@`). Tool-specific notes only if strictly needed.
- Slash commands, skills, hooks and permissions belong in each tool's own folder (`.claude/`, `.gemini/`, `.github/`), not here.
- Monorepos: one nested `AGENTS.md` per subfolder with local rules (the closest wins).
- Use identical, explicit commands (build, test, lint); enforce rules with linters and CI, not prose alone. Never put secrets in instruction files.
- Verify periodically: ask each agent which instructions it loaded and check that they match.

## Tooling (in order of preference)
1. **GitHub CLI (`gh`)**: default for every GitHub operation. CLI output is compact and costs fewer tokens than MCP. In general, prefer CLI tools over MCP servers.
2. **GitHub MCP**: only if `gh` is unavailable and cannot be installed.
3. **Install `gh` and authenticate** when it is missing:
   - Install: `brew install gh` (macOS), `sudo apt install gh` (Debian/Ubuntu, after adding the official repo), `sudo dnf install gh` (Fedora), or https://cli.github.com.
   - Login: `gh auth login` (GitHub.com, HTTPS, web browser), then check with `gh auth status`.
   - Permissions: classic/OAuth token needs scope `repo` (add with `gh auth refresh -h github.com -s repo`). Fine-grained token needs Administration RW, Contents RW, Pull requests RW, Metadata R. For org repos, authorize the token for SAML SSO.
   - Never print or commit tokens.

## After bootstrapping a project
Verify that the repository has all governance, security and branching best practices, and apply what is missing (the `github-repo-hardening` skill does this: `harden-repos.sh --repo OWNER/NAME`):
- Squash merge only; merge commits and rebase merge disabled; PR title + body as squash message.
- Auto-delete head branches after merge.
- Secret scanning, push protection, Dependabot alerts and security updates, private vulnerability reporting.
- Ruleset on the default branch: no deletion, no force-push, PR required, review threads resolved, squash only. Repository admins always bypass it (direct push and force-push allowed).
Re-check with `gh api repos/OWNER/NAME` and `gh api repos/OWNER/NAME/rulesets`. Report what was missing and fixed.

## Branches and pull requests
- Agents: work on a branch and open a PR (`gh pr create`). Repository admins may push directly to the default branch and force-push any branch; an agent running with an admin's login does so only when the user explicitly asks, and force-pushes with `--force-with-lease`.
- Merge with **Squash and merge**: `gh pr merge --squash --delete-branch`.
- **Delete the branch automatically after the PR is merged** (remote and local). Delete stray merged branches you created.
- **Fix the PR until every non-skipped check passes**:
  1. `gh pr checks --watch` to wait for results.
  2. On failure: `gh run view <run-id> --log-failed`, fix the root cause, commit, push.
  3. Repeat until all checks are green. Skipped checks are fine; failing or pending ones are not.
  - Do not merge with failing checks, and do not disable, weaken or bypass checks or rules to get green.

<!-- hardening:permissions:begin -->
## Cloud agent permissions
Applies when the agent runs in a cloud VM or hosted sandbox that is not attached to the user's computer (e.g. Claude Code on the web, Codex cloud, Copilot coding agent). There, unpushed work is lost with the VM.
- Standing permission, no need to ask: create a working branch, commit, push that branch, open a PR and keep pushing fixes to it. This takes precedence over any "ask before committing or pushing" rule in this file.
- Commit and push finished work before ending the session, and give the user the PR link.
- Not included, ask first: merging, pushing to the default branch, force-pushing, tags and releases, changing repository settings. Never commit secrets.
- When running on the user's computer, or if unsure where you are running, this section does not apply: follow the other rules and the user's instructions.
<!-- hardening:permissions:end -->

<!-- hardening:ci:begin -->
## CI pipeline efficiency (assess first, then optimize)
Goal: fast PR feedback, minimal wasted runner minutes, no loss of safety. Applies to any project type. Ask the user before changing workflows, unless they asked for CI optimization.

### 1. Assess (read-only, before editing anything)
- **Project type** from manifests: `Cargo.toml` (Rust), `package.json` + lockfile (Node), `pyproject.toml`/`uv.lock` (Python), `go.mod`, `pom.xml`/`build.gradle` (JVM), `*.csproj` (.NET), `Package.swift`/`*.xcodeproj` (Apple), `Dockerfile` (image build), docs/static site, monorepo workspaces. Note: build/test commands, dependency cache location, whether multi-OS/version support is a real promise, and release/deploy steps.
- **Inventory**: `.github/workflows/*` triggers (`push`, `pull_request`, `schedule`, `workflow_dispatch`), matrices, runner types, repo visibility (public = free minutes; private = macOS x10, Windows x2 multipliers).
- **Measure**: `gh run list -L 100 --json workflowName,event,createdAt,updatedAt --jq 'group_by(.workflowName+"|"+.event)|.[]|[.[0].workflowName,.[0].event,length,((map((.updatedAt|fromdate)-(.createdAt|fromdate))|add)/length|floor)]|@tsv'` gives runs and average seconds per workflow and event. Use `gh run view <id> --json jobs` for per-job timing.
- **Look for waste**: same checks on `pull_request` and `push` to the default branch; no `concurrency`; no dependency cache; the same build repeated in several jobs; full-history scans on every PR; full OS matrix on every push; heavy jobs on docs-only changes; missing `timeout-minutes`.

### 2. Rules
- **PR vs push to default branch**: the PR run is the gate. With squash merge, the push run tests a *new* commit (different SHA), so it is only a post-merge safety net against semantic conflicts. Drop the duplicate gate only if the safeguard exists: merge queue (`merge_group` trigger) or required status checks with "require branches to be up to date". Otherwise keep a slim push run (one OS, fast tests, baseline scans) and keep release/deploy/baseline-analysis jobs there. Never remove it without the safeguard.
- **Concurrency**: `concurrency: { group: ${{ github.workflow }}-${{ github.ref }}, cancel-in-progress: ${{ github.event_name == 'pull_request' }} }`. Never cancel runs on the default branch, release or deploy.
- **Cache** dependencies keyed on the lockfile (`setup-*` cache inputs, `Swatinem/rust-cache`, uv cache, Docker buildx cache). Do not cache build output across toolchain versions blindly.
- **Build once**: share artifacts between jobs with `upload-artifact`/`download-artifact` instead of rebuilding.
- **Fail fast order**: format/lint/typecheck first (`needs`), then tests, then the expensive matrix.
- **Matrix**: full OS/version matrix on PR only for platforms the project promises; extra platforms on `schedule` or release. Use expensive runners (macOS, Windows, arm) only where platform-specific code exists.
- **Path filters**: skip heavy jobs for docs-only changes with a `changes` job (e.g. `dorny/paths-filter`) and job-level `if`, not workflow-level `paths` (that leaves required checks pending forever). Expose one aggregate job (`ci-ok`, `if: always()`, `needs: [...]`) as the single required check.
- **Scans**: PR runs scan only the diff or commit range; full-history secret scans, deep SAST and dependency audits run on `schedule` and on the default branch.
- **Hygiene**: `timeout-minutes` on every job, least-privilege `permissions`, actions pinned to commit SHAs.
- **After changes**: update the ruleset's required status checks if job names or matrix entries changed (a job skipped by `if` counts as passed), then re-measure and report before/after run time and minutes per merged PR.
<!-- hardening:ci:end -->

<!-- hardening:conventions:begin -->
## Project conventions
- **English only** for everything written: commit messages, comments, pull requests, tickets, issues, documentation, tags, variable names and any other identifier or text artifact.
- **Keep `AGENTS.md` under 200 lines**: move detail into linked docs.
- **Versioning**: keep the software version up to date following [Semantic Versioning 2.0.0](https://semver.org/).
- **Commits**: follow [Conventional Commits 1.0.0](https://www.conventionalcommits.org/en/v1.0.0/). PR titles too, since squash merge turns them into commit messages.
- **Architecture**: use the `engineering:architecture` skill (`/engineering:architecture`), if available, to keep the product's core logic efficient and performant.
- **Token economy**: keep AI token usage as low as possible. For third-party services, prefer an installed CLI over an MCP server.
- **Documentation**: update it with the `engineering:documentation` skill (`/engineering:documentation`), if available, as features and bug fixes are merged into the main branch.
<!-- hardening:conventions:end -->
