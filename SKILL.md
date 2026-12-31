---
name: "github-repo-hardening"
description: Apply a baseline of merge, security and main-branch protection settings to one or all of the user's GitHub repos with gh-cli, after checking gh install and authorization, and report a compact summary table.
---

# GitHub repo hardening

Applies, idempotently, to each repo the user administers:
1. Merge settings: squash only, auto-delete merged branches, auto-merge disabled (PR title + body).
2. Security: secret scanning, push protection, Dependabot alerts and security updates, private vulnerability reporting.
3. Ruleset named exactly "main protection" (same name in every repo, never rename it) on the default branch: no deletion, no force-push, PR required, threads resolved, squash only. Repository admins always bypass it, so they can push and force-push directly to main; everyone else goes through a PR. Other branches are not covered, so force-push there stays open to anyone with write access, admins included (if a ruleset with that name already exists, its settings are updated to match the skill).
4. Optional: delete a named stray branch (never the default one).
5. Agent files check (step `agents`): opens one PR (branch `docs/add-ci-guidance-agents-md`, via API, never a direct push) with whatever is missing, and does nothing if all is in place or that PR/branch already exists:
   - `AGENTS.md`: appends the sections "Cloud agent permissions" (agents in a cloud VM may commit, push their branch and open PRs without asking), "CI pipeline efficiency" and "Project conventions" (English only, `AGENTS.md` under 200 lines, SemVer 2.0.0, Conventional Commits, architecture and documentation skills, low token use, CLI over MCP) from `assets/AGENTS.md`; creates the whole file if absent.
   - `CLAUDE.md`, `GEMINI.md`, `.github/copilot-instructions.md`: created as pointers to `AGENTS.md`, or the pointer line is added on top if the file exists without it. Existing text is kept; moving it into `AGENTS.md` is up to the agent (see "Agent instruction files").

Script: `scripts/harden-repos.sh` (bash, needs only `gh`). It is bundled inside this skill; the user never has to find it, download it or run it.

## Where to run it (do this first, never skip)
GitHub settings must be changed from the user's own computer, with their `gh` login. The cloud workspace has no `gh` login and its proxy blocks settings, ruleset and security writes, so a failed `gh` check there says nothing about the user's machine and is never a reason to stop. Check the computer yourself, in this order, without asking the user anything first:
1. **Load the tools**: ToolSearch `select:mcp__remote-devices__get_device_info,mcp__remote-devices__device_bash,mcp__remote-devices__device_request_folder_access`.
2. **Probe the device**: call `get_device_info`. Never say the computer is unreachable or not connected before a call has failed. If a call fails with a retry hint, retry once.
3. **Get a folder if none is connected**: call `device_request_folder_access` for the current project folder (the user approves a prompt; that is the only thing to ask). Without a folder `device_bash` may not work.
4. **Check `gh` on the device**: `device_bash` with `command -v gh && gh auth status && gh api -i user | grep -i x-oauth-scopes`. This is the real preflight; handle missing `gh` (the script installs it) and login/scope problems as in the Procedure.
5. **Deploy a temporary copy on the device** with `device_bash`, keeping the layout the script needs: write `scripts/harden-repos.sh` and `assets/AGENTS.md` (heredocs with a quoted delimiter) under `/tmp/github-repo-hardening/`, `chmod +x` the script. Run every command below from there, then delete the copy.
6. If `gh` is not logged in (exit 11/12), the only manual step is `gh auth login` (or `gh auth refresh -h github.com -s repo`) in the user's Terminal, because it needs their browser. Say it in one line, then rerun the preflight yourself once they confirm.
7. Only if no `device_*` tool exists after the tool search, or `get_device_info` and `device_request_folder_access` both fail: say so in one line and tell the user to open this chat in the Claude desktop app with the computer online and use "Add folder". Do not ask for "trusted devices" or other account settings. Offer the script as an attachment only as a last resort, with the exact commands to paste.
Never hand the user a script or ask "run it yourself" while a device shell can be reached.

## Procedure

1. **Preflight**: `harden-repos.sh --preflight`. It installs `gh` if missing (brew/apt/dnf) and checks login and the `repo` scope.
   - Exit 10/11/12 (not installed / not logged in / missing scope): relay the step-by-step guide the script printed, translated if needed, and stop until the user confirms.
2. **Dry run**: `harden-repos.sh --dry-run [--owner X | --repo owner/name ...]`. Show the repo list (count, skipped non-admin repos). Forks and archived repos are excluded unless `--include-forks`.
3. **Go-ahead**: applying to many repos changes shared settings and blocks direct pushes to main for non-admins. Unless the user already asked to apply to all repos (or invoked the skill on a named repo), ask once, naming the repos count and the effect.
4. **Apply**: same command without `--dry-run`. Useful flags: `--delete-branch NAME`, `--skip merge,secrets,alerts,fixes,pvr,ruleset,branch,agents`, `--include-forks`.
5. **Report synthetically**: return only the summary table (one row per repo, ✓/✗/~/-), one totals line, the list of agent file PR links opened (the PRs are left for the user to review and merge), and for failures a one-line cause each with the fix. Never paste raw `gh` output.

When invoked without a repo name, use the current project's repo (`gh repo view --json nameWithOwner` on the device, in the connected folder); if none can be determined, run the dry run for the user's own repos and ask which to apply.

## AGENTS.md for projects
`assets/AGENTS.md` is a ready template: tool preference (gh CLI first, GitHub MCP only as fallback, install and authenticate gh with the right scopes if missing), post-bootstrap governance verification, squash-merge with automatic branch deletion, and "fix the PR until all non-skipped checks pass".
- When bootstrapping a new project, copy it to the repo root as `AGENTS.md` (merge into an existing one instead of overwriting), then run the procedure above on that repo (`--repo owner/name`) to verify and fix the repo's governance, security and branching settings.
- It also carries a "CI pipeline efficiency" section: assess the project type and the existing workflows first (read-only, with run-time measurements), then apply project-agnostic rules (PR vs push-to-main duplication, concurrency, caching, build once, matrix, path filters, scans, required-check hygiene). When bootstrapping or hardening a repo, run that assessment and propose changes; apply them only with the user's approval.
- General rule it encodes: prefer CLI tools over MCP servers (fewer tokens).

## Agent instruction files
Agent instructions live in `AGENTS.md` only (single source of truth, self-contained, no `@` imports or tool-specific syntax inside it; detail docs via markdown links). `CLAUDE.md` and `GEMINI.md` reference it with `@AGENTS.md`; `.github/copilot-instructions.md` gets a plain pointer line (no `@`, Copilot reads `AGENTS.md` natively). Tool-specific things (commands, skills, hooks, permissions) stay in each tool's folder; monorepos use nested `AGENTS.md`; no secrets; commands explicit and enforced by linters/CI. When bootstrapping or hardening a repo, if instructions are found in the pointer files, move them into `AGENTS.md` and leave the reference, via PR, never a direct push. The template (`assets/AGENTS.md`) states these rules. The support claims per tool (Gemini, Copilot, Codex, Mistral) come from an unverified discussion: re-check current docs before relying on them.

## Existing policies on the default branch
Before touching rulesets the script looks for other branch rulesets and classic branch protection on the default branch.
- "main protection" already exists: its settings are updated to the skill's. If other policies are active too, the row shows `?`: they are untouched, but unless they also let admins bypass, they still block admin pushes. Ask the user whether to keep or delete them, then rerun as below.
- Other policies exist and "main protection" does not: nothing is created, the row shows `?` and a "Decisions needed" line lists the old policies. Ask the user (AskUserQuestion, naming the old policies): create "main protection" and keep the old ones, create it and delete the old ones, or leave the repo as is. Then rerun with `--repo OWNER/NAME --skip merge,secrets,alerts,fixes,pvr,branch,agents --existing-rulesets keep|replace` for that repo only. `replace` creates the new ruleset first and deletes the old policies afterwards. Never delete old policies without the user's explicit choice.
- No other policies: created as usual.

## Admin bypass and agents
An agent using the admin's `gh`/git login also bypasses the ruleset, so GitHub will not stop it from pushing to main. Agents still work through a branch and a PR; they push to main or force-push only when the user explicitly asks for it, and force-push with `--force-with-lease`.

## Interpreting results
- `~` (n/a): feature not offered for that repo's plan/visibility (e.g. secret scanning on private repos needs GitHub Secret Protection; rulesets on private repos need Pro/Team). Not an error; mention once.
- `✗` 403: token lacks admin on that repo or org SSO not authorized; 404 on a feature: not enabled for the account.
- Exit code 1 means at least one real failure; re-running is safe.
