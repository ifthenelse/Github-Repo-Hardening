# GitHub Repo Hardening

![GitHub Repo Hardening logo](docs/assets/icon.png)

Apply a GitHub baseline for squash merges, security settings and default-branch protection. The skill uses the GitHub CLI and reports each operation by repository.

## Install

```sh
npx skills add ifthenelse/Github-Repo-Hardening --skill github-repo-hardening -a codex
```

See the [installation guide](docs/install.md) for Claude Code, Continue, Cursor, Goose, Hermes Agent, Aider and Ollama.

## Use

Ask your agent to dry-run `github-repo-hardening` on `OWNER/REPO`. From a checkout, you can run it directly:

```sh
bash scripts/harden-repos.sh --preflight
bash scripts/harden-repos.sh --dry-run --repo OWNER/REPO
bash scripts/harden-repos.sh --repo OWNER/REPO
```

The baseline configures squash merges, branch cleanup, GitHub security features and a default-branch ruleset. It grants repository admins a ruleset bypass. Review any existing rulesets and required checks before applying. Branch deletion is optional. The agent-instructions step opens a pull request.

[Skill instructions](SKILL.md) · [Changelog](CHANGELOG.md) · [Project site](https://ifthenelse.github.io/Github-Repo-Hardening/)
