# Install GitHub Repo Hardening

[Skills.sh listing](https://skills.sh/ifthenelse/github-repo-hardening/github-repo-hardening)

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
