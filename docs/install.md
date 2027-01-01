# Install GitHub Repo Hardening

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

For Continue, replace `.agents/skills` in both commands with `.continue/skills`. Open a new agent session and ask it to use `github-repo-hardening`. See the [installation guide](install.md) for Aider and prerequisites.

### Skills.sh

For a reproducible installation, review the publisher and pin a reviewed Git commit. Apply the same review before updating a marketplace plugin.

```sh
npx skills add ifthenelse/Github-Repo-Hardening --skill github-repo-hardening
```

### Aider

Clone the skill next to your target working tree. Open Aider from that target project with the skill entry point as read-only context:

```sh
git clone https://github.com/ifthenelse/Github-Repo-Hardening.git ../github-repo-hardening-skill
aider --read ../github-repo-hardening-skill/SKILL.md
```

Then ask: “Dry-run GitHub Repo Hardening on OWNER/REPO and show what would change.” If Aider needs a bundled file, add it with `/read-only`, using its path in the skill checkout. Keep scripts/harden-repos.sh and assets/AGENTS.md accessible. Run any required shell steps in the target project's terminal or with Aider's `/run`.

Follow the skill-specific prerequisites even when your agent can load the instructions. For an agent without native skill discovery, open the skill's `SKILL.md` and provide its companion files from the same checkout.

### GitHub access

Use Bash and an authenticated GitHub CLI session. Confirm your permissions with `gh auth status` and the script's `--preflight`, then use `--dry-run --repo OWNER/REPO`. Use a targeted administrative credential for write operations. On Windows, use Bash in WSL or Git Bash.
