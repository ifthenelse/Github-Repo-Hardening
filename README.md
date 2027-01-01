# GitHub Repo Hardening

<img src="docs/assets/icon.png" width="300" height="300" alt="GitHub Repo Hardening logo">

Agent skill for standardizing GitHub merge policies, repository security settings and default-branch protection with the GitHub CLI.

## Installation

### Codex marketplace

```sh
codex plugin marketplace add ifthenelse/Github-Repo-Hardening
codex plugin add github-repo-hardening@github-repo-hardening
```

### Claude Code marketplace

Inside Claude Code, run:

```text
/plugin marketplace add ifthenelse/Github-Repo-Hardening
/plugin install github-repo-hardening@github-repo-hardening
```

### Gemini CLI

```sh
gemini skills install https://github.com/ifthenelse/Github-Repo-Hardening.git --scope workspace
```

### Other agents

In the root of your project, choose the skill directory for your client and clone the repository into it. These are project-level skill directories.

| Agents | Directory |
| --- | --- |
| Cursor, GitHub Copilot, Windsurf, Cline, Amp, Antigravity, OpenClaw and Goose | `.agents/skills/` |
| Continue | `.continue/skills/` |
| Hermes Agent | `.agents/skills/` |

For example, to install in the shared project skill directory:

```sh
mkdir -p .agents/skills
git clone https://github.com/ifthenelse/Github-Repo-Hardening.git .agents/skills/github-repo-hardening
```

For Continue, replace `.agents/skills` in both commands with `.continue/skills`. Open a new agent session and ask it to use `github-repo-hardening`. See the [installation guide](docs/install.md) for Aider and prerequisites.

### Skills.sh

For a reproducible installation, review the publisher and pin a reviewed Git commit. Apply the same review before updating a marketplace plugin.

```sh
npx skills add ifthenelse/Github-Repo-Hardening --skill github-repo-hardening
```

## Use

Ask your agent to dry-run `github-repo-hardening` on `OWNER/REPO`. From a checkout, you can run it directly:

```sh
bash scripts/harden-repos.sh --preflight
bash scripts/harden-repos.sh --dry-run --repo OWNER/REPO
bash scripts/harden-repos.sh --repo OWNER/REPO
```

The baseline configures squash merges, branch cleanup, GitHub security features and a default-branch ruleset. New rulesets require pull requests for repository administrators. Review any existing rulesets and required checks before applying. Branch deletion is optional. The agent-instructions step opens a pull request.

[Skill instructions](SKILL.md) · [Changelog](CHANGELOG.md) · [Project site](https://ifthenelse.github.io/Github-Repo-Hardening/)
