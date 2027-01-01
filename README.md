# GitHub Repo Hardening

<img src="docs/assets/icon.png" width="300" height="300" alt="GitHub Repo Hardening logo">

Agent skill for standardizing GitHub merge policies, repository security settings and default-branch protection with the GitHub CLI.

## Installation

[Find GitHub Repo Hardening on Skills.sh](https://skills.sh/ifthenelse/github-repo-hardening/github-repo-hardening).

Run one command from your project directory with Node.js 22.20 or later and npm. The Skills.sh command prompts you to select an agent. The other commands target a specific client.

| Install via | Command |
| --- | --- |
| Skills.sh | `npx skills add ifthenelse/Github-Repo-Hardening --skill github-repo-hardening` |
| Claude Code | `npx skills add ifthenelse/Github-Repo-Hardening --skill github-repo-hardening -a claude-code` |
| Cursor | `npx skills add ifthenelse/Github-Repo-Hardening --skill github-repo-hardening -a cursor` |
| Codex | `npx skills add ifthenelse/Github-Repo-Hardening --skill github-repo-hardening -a codex` |
| GitHub Copilot | `npx skills add ifthenelse/Github-Repo-Hardening --skill github-repo-hardening -a github-copilot` |
| Windsurf | `npx skills add ifthenelse/Github-Repo-Hardening --skill github-repo-hardening -a windsurf` |
| Gemini CLI | `npx skills add ifthenelse/Github-Repo-Hardening --skill github-repo-hardening -a gemini-cli` |
| Cline | `npx skills add ifthenelse/Github-Repo-Hardening --skill github-repo-hardening -a cline` |
| Amp | `npx skills add ifthenelse/Github-Repo-Hardening --skill github-repo-hardening -a amp` |
| Antigravity | `npx skills add ifthenelse/Github-Repo-Hardening --skill github-repo-hardening -a antigravity` |
| OpenClaw | `npx skills add ifthenelse/Github-Repo-Hardening --skill github-repo-hardening -a openclaw` |
| Hermes Agent | `npx skills add ifthenelse/Github-Repo-Hardening --skill github-repo-hardening -a hermes-agent --global` |
| Continue | `npx skills add ifthenelse/Github-Repo-Hardening --skill github-repo-hardening -a continue` |
| Goose | `npx skills add ifthenelse/Github-Repo-Hardening --skill github-repo-hardening -a goose` |

Hermes Agent uses a global install in its active profile. Open or reload your agent in the target project and ask it to use `github-repo-hardening`. In Codex, you can invoke `$github-repo-hardening`. For GitHub Copilot, use an [Agent Skills-compatible client](https://docs.github.com/en/copilot/concepts/agents/about-agent-skills).

The client list includes the ten featured on the [Skills.sh homepage](https://skills.sh), plus Hermes Agent, Continue and Goose.

[Aider, manual installation and prerequisites](docs/install.md)

## Use

Ask your agent to dry-run `github-repo-hardening` on `OWNER/REPO`. From a checkout, you can run it directly:

```sh
bash scripts/harden-repos.sh --preflight
bash scripts/harden-repos.sh --dry-run --repo OWNER/REPO
bash scripts/harden-repos.sh --repo OWNER/REPO
```

The baseline configures squash merges, branch cleanup, GitHub security features and a default-branch ruleset. It grants repository admins a ruleset bypass. Review any existing rulesets and required checks before applying. Branch deletion is optional. The agent-instructions step opens a pull request.

[Skill instructions](SKILL.md) · [Changelog](CHANGELOG.md) · [Project site](https://ifthenelse.github.io/Github-Repo-Hardening/)
