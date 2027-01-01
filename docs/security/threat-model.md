# GitHub Repo Hardening threat model

This review covers the skill source, its marketplace bundle, installation and publication surfaces, and repository workflows. Priorities reflect impact and required access. The public scanner verdicts describe older snapshots and will be reassessed by their providers.

The user selects repositories and signs in to GitHub CLI. The Bash script reads repository metadata and existing instructions, changes selected GitHub settings and can propose changes to instruction files through a pull request. The GitHub credential, repository settings, rulesets and default-branch history are the primary assets.

| Priority | Risk and scanner mapping | Mitigation and remaining exposure |
| --- | --- | --- |
| High | E004 and W011. Imported files and CI logs cross into the agent context. Instructions that grant standing authority could trigger unapproved pushes or PRs. | Remove the standing authorization from the shipped template and this repository. Require authorization for the current task. Treat fetched text as data. Existing downstream copies need a separate review. |
| High | W013 and Gen Agent Trust Hub privilege escalation. Implicit package installation crossed from a repository tool into the host package manager. Replacing rulesets could remove required reviews and checks. | Require GitHub CLI as a prerequisite. Preserve existing rulesets and remove policy deletion. New rulesets have no bypass actors. |
| High | W013. A broad target or branch deletion can affect unrelated work or protected history. | Require explicit repository targets for apply, validate identifiers, check branch protection and reject the default branch. Branch deletion still requires explicit authorization. |
| Medium | W012. A mutable repository reference or marketplace update can change executable instructions and scripts. | Review the publisher and pin a reviewed commit. CI checks the distributed copy against the canonical files. |
| Medium | An over-scoped or compromised GitHub token can change repository state outside the intended targets. Concurrent setting changes may leave a partially applied baseline. | Use repository-scoped credentials and review the reported step results. GitHub evaluates authorization per operation. |
| Low | Error text and public pull requests can disclose repository or account details. | Review summaries and diffs before sharing. Omit credentials and raw logs from reports. |

## Verification

The Security audit workflow checks changed Git history for secrets on pull requests and pushes, scans reachable history on schedule, checks GitHub Actions configuration, and compares packaged skill files with the canonical copies.
The workflow also runs ShellCheck.

Public scanner reports from [Snyk](https://skills.sh/ifthenelse/github-repo-hardening/github-repo-hardening/security/snyk), [Gen Agent Trust Hub](https://skills.sh/ifthenelse/github-repo-hardening/github-repo-hardening/security/agent-trust-hub), and [Socket](https://skills.sh/ifthenelse/github-repo-hardening/github-repo-hardening/security/socket).

## Snyk release gate

GitHub release workflows scan the exact commit before publishing. Configure
`SNYK_TOKEN` as a GitHub Actions secret in each repository. The audit can also
run separately by dispatching **Snyk release audit** on the default branch.

The gate scans both skill entry points and their resources from a snapshot of
tracked files. Snyk receives the submitted skill content for analysis. The
workflow prints finding names and scores and fails on high or critical results
(scores of 600 or greater), missing results, and scanner or authentication
errors. Low and medium scores remain visible in the log. This scan does not
refresh the public Skills.sh report.

[Agent Scan JSON format](https://github.com/snyk/agent-scan/blob/v0.7.5/docs/json-output.md) · [Risk scores](https://github.com/snyk/agent-scan/blob/v0.7.5/docs/risks.md#risk-scores)
