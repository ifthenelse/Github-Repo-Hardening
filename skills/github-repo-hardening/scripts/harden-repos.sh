#!/usr/bin/env bash
# harden-repos.sh — apply a baseline of merge, security and branch-protection
# settings to one repo or to every repo you administer. Idempotent.
#
# Exit codes: 0 ok | 1 some step failed | 10 gh missing | 11 not logged in
#             12 missing token scope | 2 bad usage
set -o pipefail

SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
OWNER=""; REPOS=(); INCLUDE_FORKS=0; DRY=0; VERBOSE=0
DELETE_BRANCH=""; EXISTING=ask; SKIP=""; PREFLIGHT_ONLY=0
RULESET_NAME="main protection"

usage() { cat <<U
Usage: $0 [options]
  --owner NAME        user/org whose repos to harden (default: authenticated user)
  --repo OWNER/NAME   harden only this repo (repeatable; overrides --owner listing)
  --include-forks     include forks (default: skipped); archived repos are always skipped
  --delete-branch B   also delete branch B where it exists (never the default branch)
  --existing-rulesets M  what to do when the repo has other branch policies (they can still block admin pushes):
                      ask (default: report), keep (add the baseline alongside existing policies)
  --skip LIST         comma list of: merge,secrets,alerts,fixes,pvr,ruleset,branch,agents
  --dry-run           show what would run, change nothing
  --preflight         only check gh and authorization
  -v                  show raw error messages in the failure detail
U
}

while [ $# -gt 0 ]; do
  case "$1" in
    --owner|--repo|--delete-branch|--existing-rulesets|--skip)
      if [ "$#" -lt 2 ] || [[ "$2" == --* ]]; then
        printf 'Missing value for %s\n' "$1" >&2
        exit 2
      fi
      ;;
  esac
  case "$1" in
    --owner) OWNER=$2; shift 2;;
    --repo) REPOS+=("$2"); shift 2;;
    --include-forks) INCLUDE_FORKS=1; shift;;
    --delete-branch) DELETE_BRANCH=$2; shift 2;;
    --existing-rulesets) EXISTING=$2; shift 2;;
    --skip) SKIP=$2; shift 2;;
    --dry-run) DRY=1; shift;;
    --preflight) PREFLIGHT_ONLY=1; shift;;
    -v) VERBOSE=1; shift;;
    -h|--help) usage; exit 0;;
    *) echo "Unknown option: $1" >&2; usage >&2; exit 2;;
  esac
done

case "$EXISTING" in
  ask|keep) ;;
  *) printf 'Invalid --existing-rulesets mode: %s\n' "$EXISTING" >&2; exit 2;;
esac

if [ "$DRY" -eq 0 ] && [ "$PREFLIGHT_ONLY" -eq 0 ] && [ "${#REPOS[@]}" -eq 0 ]; then
  echo "Apply requires one or more explicit --repo OWNER/NAME targets." >&2
  exit 2
fi
for repo in "${REPOS[@]}"; do
  if ! [[ "$repo" =~ ^[a-zA-Z0-9][a-zA-Z0-9-]*/[a-zA-Z0-9_.-]+$ && "${repo#*/}" != "." && "${repo#*/}" != ".." ]]; then
    echo "Invalid repository target." >&2
    exit 2
  fi
done
if [ -n "$DELETE_BRANCH" ] && ! git check-ref-format "refs/heads/$DELETE_BRANCH"; then
  echo "Invalid branch ref." >&2
  exit 2
fi

# ---------- 0. Preflight ----------
guide_login() { cat <<'G'
PREFLIGHT: gh is not authenticated.
  1. Run:  gh auth login
  2. Choose: GitHub.com -> HTTPS -> "Login with a web browser"
  3. Copy the one-time code shown, press Enter, paste it in the browser and authorize.
  4. Verify with:  gh auth status
  5. Re-run this script.
G
}
guide_scopes() { cat <<'G'
PREFLIGHT: the gh token lacks the required scope ("repo").
  Classic token / OAuth login (simplest):
    1. Run:  gh auth refresh -h github.com -s repo
    2. Authorize in the browser, then re-run this script.
  Fine-grained token (if you use GH_TOKEN or --with-token):
    1. GitHub -> Settings -> Developer settings -> Personal access tokens -> Fine-grained tokens -> Generate new token
    2. Repository access: only the repositories you want to harden
    3. Repository permissions: Administration = Read and write; Contents = Read and write; Metadata = Read-only
    4. Generate, then:  gh auth login --with-token   (paste token, Ctrl-D)
  Organization repos: you must be repo admin, and if the org enforces SAML SSO
  open Settings -> Tokens -> "Configure SSO" -> Authorize for that org.
G
}

preflight() {
  if ! command -v gh >/dev/null 2>&1; then
    echo "PREFLIGHT: install GitHub CLI from https://cli.github.com and rerun." >&2
    exit 10
  fi
  if ! gh auth status >/dev/null 2>&1; then guide_login >&2; exit 11; fi
  local hdr scopes
  hdr=$(gh api -i user 2>/dev/null | tr -d '\r' | grep -i '^x-oauth-scopes:' || true)
  scopes=$(printf '%s' "${hdr#*:}" | tr -d '[:space:]')
  if [ -n "$scopes" ]; then
    case ",$scopes," in *,repo,*) ;; *) guide_scopes >&2; exit 12;; esac
  else
    echo "PREFLIGHT: no classic scopes advertised; GitHub checks permissions per operation." >&2
  fi
  echo "PREFLIGHT: ok ($(gh --version | head -1); user $(gh api user --jq .login))" >&2
}
preflight
[ $PREFLIGHT_ONLY -eq 1 ] && exit 0

# ---------- Repo discovery ----------
if [ ${#REPOS[@]} -eq 0 ]; then
  listargs=(--no-archived --limit 1000 --json 'nameWithOwner,viewerPermission')
  [ $INCLUDE_FORKS -eq 0 ] && listargs+=(--source)
  ALL=$(gh repo list ${OWNER:+"$OWNER"} "${listargs[@]}" --jq '.[]|[.nameWithOwner,.viewerPermission]|@tsv') || { echo "Cannot list repos" >&2; exit 1; }
  NOADMIN=0
  while IFS=$'\t' read -r name perm; do
    [ -z "$name" ] && continue
    if [ "$perm" = "ADMIN" ]; then REPOS+=("$name"); else NOADMIN=$((NOADMIN+1)); fi
  done <<< "$ALL"
else NOADMIN=0; fi
[ ${#REPOS[@]} -eq 0 ] && { echo "No repositories to process."; exit 0; }

# Explicit targets must pass the same admin, archive and fork checks as discovery.
eligible=()
for r in "${REPOS[@]}"; do
  metadata=$(gh api "repos/$r" --jq '[.full_name, .permissions.admin, .archived, .fork] | @tsv') || exit 1
  IFS=$'\t' read -r name admin archived fork <<< "$metadata"
  if [ "$admin" != true ]; then
    NOADMIN=$((NOADMIN+1))
  elif [ "$archived" = true ] || { [ "$fork" = true ] && [ "$INCLUDE_FORKS" -eq 0 ]; }; then
    printf 'Skipping archived or excluded fork: %s\n' "$name" >&2
  else
    eligible+=("$name")
  fi
done
REPOS=("${eligible[@]}")

TMP=$(mktemp); trap 'rm -f "$TMP"' EXIT
skip() { case ",$SKIP," in *,"$1",*) return 0;; esac; return 1; }

# ---------- Steps (each prints errors on failure) ----------
step_merge()   { gh api -X PATCH "repos/$1" -F allow_squash_merge=true -F allow_merge_commit=false -F allow_rebase_merge=false -F delete_branch_on_merge=true -F allow_auto_merge=false -f squash_merge_commit_title=PR_TITLE -f squash_merge_commit_message=PR_BODY; }
step_secrets() { printf '%s' '{"security_and_analysis":{"secret_scanning":{"status":"enabled"},"secret_scanning_push_protection":{"status":"enabled"}}}' | gh api -X PATCH "repos/$1" --input -; }
step_alerts()  { gh api -X PUT "repos/$1/vulnerability-alerts"; }
step_fixes()   { gh api -X PUT "repos/$1/automated-security-fixes"; }
step_pvr()     { gh api -X PUT "repos/$1/private-vulnerability-reporting"; }
step_ruleset() {
  local body
  body=$(cat <<J
{"name":"$RULESET_NAME","target":"branch","enforcement":"active","bypass_actors":[],
 "conditions":{"ref_name":{"include":["~DEFAULT_BRANCH"],"exclude":[]}},
 "rules":[{"type":"deletion"},{"type":"non_fast_forward"},
  {"type":"pull_request","parameters":{"required_approving_review_count":0,"dismiss_stale_reviews_on_push":false,
   "require_code_owner_review":false,"require_last_push_approval":false,"required_review_thread_resolution":true,
   "allowed_merge_methods":["squash"]}}]}
J
)
  local list ours="" others="" classic=0 def rid rname ren listing=""
  list=$(gh api "repos/$1/rulesets?includes_parents=true&per_page=100" --paginate --jq '.[]|select(.target=="branch")|[.id,.name,.enforcement]|@tsv' 2>&1) || { echo "$list"; return 1; }
  while IFS=$'\t' read -r rid rname ren; do
    [ -z "$rid" ] && continue
    if [ "$rname" = "$RULESET_NAME" ]; then ours=$rid; else others="$others $rid"; listing="$listing; $rname ($ren)"; fi
  done <<< "$list"
  def=$(gh api "repos/$1" --jq .default_branch 2>/dev/null)
  if [ -n "$def" ] && gh api "repos/$1/branches/$def/protection" >/dev/null 2>&1; then classic=1; listing="$listing; classic branch protection"; fi
  if [ -n "$ours" ]; then
    echo "Existing main protection ruleset retained. Review its settings in GitHub."
    return 3
  fi
  if [ "$EXISTING" = ask ] && { [ -n "$others" ] || [ "$classic" -eq 1 ]; }; then
    echo "Existing policies on $def:${listing#;}. Review before adding the baseline with --existing-rulesets keep."
    return 6
  fi
  printf '%s' "$body" | gh api -X POST "repos/$1/rulesets" --input -

}
step_branch() {
  local def; def=$(gh api "repos/$1" --jq .default_branch 2>&1) || { echo "$def"; return 1; }
  [ "$def" = "$DELETE_BRANCH" ] && { echo "ABSENT-OR-DEFAULT: refusing to delete default branch"; return 3; }
  local encoded protected
  encoded=$(jq -rn --arg name "$DELETE_BRANCH" '$name | @uri') || return 1
  protected=$(gh api "repos/$1/branches/$encoded" --jq .protected) || return 1
  [ "$protected" = false ] || { echo "Protected branch retained."; return 3; }
  gh api -X DELETE "repos/$1/git/refs/heads/$encoded"
}

# fetch <repo> <path> <ref>: sets CUR and SHA. Returns 0 found, 1 missing, 2 error (message in CUR)
fetch() {
  SHA=""
  if CUR=$(gh api -H "Accept: application/vnd.github.raw" "repos/$1/contents/$2?ref=$3" 2>&1); then
    SHA=$(gh api "repos/$1/contents/$2?ref=$3" --jq .sha 2>&1) || { CUR=$SHA; return 2; }
    return 0
  fi
  grep -q 'HTTP 404' <<< "$CUR" || return 2
  CUR=""; return 1
}
# put <repo> <path> <branch> <sha or empty>: commits stdin as the file content
put() {
  local b64; b64=$(base64 | tr -d '\n')
  gh api -X PUT "repos/$1/contents/$2" -f message="docs: update $2" -f content="$b64" -f branch="$3" ${4:+-f sha="$4"} >/dev/null
}
# Opens one PR that adds the missing AGENTS.md sections and makes the tool files point to AGENTS.md.
step_agents() {
  local R=$1 br="docs/add-ci-guidance-agents-md" tpl="$SCRIPT_DIR/../assets/AGENTS.md" def base work rc f ptr main sec title i=0
  [ -f "$tpl" ] || { echo "template $tpl not found"; return 1; }
  def=$(gh api "repos/$R" --jq .default_branch 2>&1) || { echo "$def"; return 1; }
  [ "$(gh pr list -R "$R" --head "$br" --state open --json number --jq length 2>/dev/null)" = "0" ] || { echo "PR already open"; return 4; }
  base=$(gh api "repos/$R/git/ref/heads/$def" --jq .object.sha 2>/dev/null) || { echo "no commits on $def (empty repo)"; return 4; }
  gh api "repos/$R/git/ref/heads/$br" >/dev/null 2>&1 && { echo "branch $br already exists"; return 4; }
  work=$(mktemp -d)   # one <n>.path, <n>.sha and <n>.body per file to change

  fetch "$R" AGENTS.md "$def"; rc=$?; main=$CUR
  [ $rc -eq 2 ] && { echo "$CUR"; rm -rf "$work"; return 1; }
  if [ $rc -eq 1 ]; then cat "$tpl" > "$work/0.body"
  else
    printf '%s\n' "$CUR" > "$work/0.body"
    for sec in permissions ci conventions; do
      case $sec in permissions) title="Cloud agent permissions";; ci) title="CI pipeline efficiency";; conventions) title="Project conventions";; esac
      grep -qE "hardening:$sec:begin|^#+ .*$title" <<< "$CUR" && continue
      { echo; sed -n "/hardening:$sec:begin/,/hardening:$sec:end/p" "$tpl"; } >> "$work/0.body"
    done
  fi
  if [ "$(cat "$work/0.body")" != "$main" ]; then echo AGENTS.md > "$work/0.path"; echo "$SHA" > "$work/0.sha"; fi

  for f in CLAUDE.md GEMINI.md .github/copilot-instructions.md; do
    i=$((i+1))
    case $f in .github/*) ptr="Follow the instructions in AGENTS.md at the repository root.";; *) ptr="@AGENTS.md";; esac
    fetch "$R" "$f" "$def"; rc=$?
    [ $rc -eq 2 ] && { echo "$CUR"; rm -rf "$work"; return 1; }
    # already a pointer, or a symlink to AGENTS.md (the API returns the target's content)
    if [ $rc -eq 0 ]; then case $f in
        .github/*) grep -q 'AGENTS\.md' <<< "$CUR" && continue;;
        *) grep -qE '(^|[[:space:]])@(\./)?AGENTS\.md' <<< "$CUR" && continue;;
      esac; [ -n "$main" ] && [ "$CUR" = "$main" ] && continue; fi
    { echo "$ptr"; [ -n "$CUR" ] && printf '\n%s\n' "$CUR"; } > "$work/$i.body"
    echo "$f" > "$work/$i.path"; echo "$SHA" > "$work/$i.sha"
  done
  ls "$work"/*.path >/dev/null 2>&1 || { echo "agent files already up to date"; rm -rf "$work"; return 4; }

  gh api -X POST "repos/$R/git/refs" -f ref="refs/heads/$br" -f sha="$base" >/dev/null || { rm -rf "$work"; return 1; }
  rc=0
  for f in "$work"/*.path; do
    put "$R" "$(cat "$f")" "$br" "$(cat "${f%.path}.sha")" < "${f%.path}.body" || { rc=1; break; }
  done
  rm -rf "$work"
  [ $rc -eq 0 ] && { gh pr create -R "$R" --head "$br" --base "$def" --title "docs: align agent instruction files" \
    --body "Adds the missing sections to AGENTS.md (cloud agent permissions, CI pipeline efficiency, project conventions) and makes CLAUDE.md, GEMINI.md and .github/copilot-instructions.md point to it. Existing text is kept. Opened by the github-repo-hardening skill." || rc=1; }
  # a leftover branch would make the next run skip this repo
  [ $rc -ne 0 ] && gh api -X DELETE "repos/$R/git/refs/heads/$br" >/dev/null 2>&1
  return $rc
}

run() { # run <repo> <key> <fn>
  local repo=$1 key=$2 fn=$3 out rc st msg=""
  if skip "$key"; then st=skip
  elif [ "$key" = branch ] && [ -z "$DELETE_BRANCH" ]; then st=skip
  elif [ $DRY -eq 1 ]; then st=dry
  else
    out=$("$fn" "$repo" </dev/null 2>&1); rc=$?
    if [ $rc -eq 0 ]; then st=ok; msg=$(echo "$out" | grep -m1 '^https://')
    elif [ $rc -eq 4 ]; then st=skip; msg="$out"
    elif [ $rc -eq 3 ]; then st=skip; msg="$out"
    elif [ $rc -eq 6 ]; then st=ask; msg="$out"
    elif grep -qiE 'advanced security|secret protection|upgrade to|not available for|only available|requires a (pro|team)|plan' <<< "$out"; then st=na; msg=$(grep -m1 -E '^gh:|message' <<< "$out" || head -n 1 <<< "$out")
    else st=fail; msg=$(grep -m1 '^gh:' <<< "$out" || head -n 1 <<< "$out"); fi
  fi
  printf '%s\t%s\t%s\t%s\n' "$repo" "$key" "$st" "$(echo "$msg" | cut -c1-400)" >> "$TMP"
}

KEYS="merge secrets alerts fixes pvr ruleset branch agents"
for r in "${REPOS[@]}"; do
  run "$r" merge step_merge; run "$r" secrets step_secrets; run "$r" alerts step_alerts
  run "$r" fixes step_fixes; run "$r" pvr step_pvr; run "$r" ruleset step_ruleset; run "$r" branch step_branch; run "$r" agents step_agents
done

# ---------- Synthetic report ----------
sym() { case "$1" in ok) printf '✓';; fail) printf '✗';; na) printf '~';; dry) printf '·';; ask) printf '?';; *) printf '-';; esac; }
st_of() { awk -F'\t' -v r="$1" -v k="$2" '$1==r&&$2==k{print $3}' "$TMP"; }

[ $DRY -eq 1 ] && echo "DRY RUN — nothing was changed ('·' = would run)"
printf '%-38s %s\n' "REPO" "merge secrets alerts fixes pvr ruleset branch agents"
for r in "${REPOS[@]}"; do
  line=""; for k in $KEYS; do
    case $k in merge) w=6;; secrets) w=8;; alerts) w=7;; fixes) w=6;; pvr) w=4;; ruleset) w=8;; branch) w=7;; *) w=6;; esac
    line="$line$(sym "$(st_of "$r" "$k")")$(printf '%*s' "$w" '')"; done
  printf '%-38s %s\n' "$r" "$line"
done
echo "Legend: ✓ applied  ✗ failed  ~ not available on plan/visibility  - skipped  ? decision needed  · dry-run"

OKC=$(awk -F'\t' '$3=="ok"' "$TMP" | wc -l | tr -d ' ')
FAILC=$(awk -F'\t' '$3=="fail"' "$TMP" | wc -l | tr -d ' ')
NAC=$(awk -F'\t' '$3=="na"' "$TMP" | wc -l | tr -d ' ')
echo "Repos: ${#REPOS[@]} | steps ok: $OKC | failed: $FAILC | n/a: $NAC | skipped (no admin): $NOADMIN"

if [ "$FAILC" -gt 0 ] || { [ "$NAC" -gt 0 ] && [ $VERBOSE -eq 1 ]; }; then
  echo "Details:"
  awk -F'\t' '$3=="fail"||$3=="na"{printf "  %s [%s] %s: %s\n",$1,$2,$3,$4}' "$TMP"
fi
PRS=$(awk -F'\t' '$2=="agents"&&$3=="ok"{printf "  %s -> %s\n",$1,$4}' "$TMP")
[ -n "$PRS" ] && { echo "Agent file PRs opened:"; echo "$PRS"; }
ASKS=$(awk -F'\t' '$3=="ask"{printf "  %s [%s]: %s\n",$1,$2,$4}' "$TMP")
[ -n "$ASKS" ] && { echo "Decisions needed:"; echo "$ASKS"; }
[ "$FAILC" -gt 0 ] && exit 1
exit 0
