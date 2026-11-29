#!/usr/bin/env bash
set -euo pipefail
: "${BASE_BRANCH:?Missing default branch}"
: "${GH_TOKEN:?Missing sync token}"
branch=automation/upstream-sync
git config user.name 'upstream-sync'
git config user.email '41898282+github-actions[bot]@users.noreply.github.com'
git fetch --no-tags https://github.com/zammad/zammad-docker-compose.git master
upstream=$(git rev-parse FETCH_HEAD)
ours=$(git rev-parse HEAD)
if git merge-base --is-ancestor "$upstream" "$ours"; then
  echo "Already synchronized with $upstream"
  exit 0
fi
if [[ $(gh pr list --state open --head "$branch" --json number --jq length) != 0 ]]; then
  echo "::notice::An upstream PR is already open. Review it before the next synchronization."
  exit 0
fi
if git ls-remote --exit-code --heads origin "$branch" >/dev/null; then
  echo "::error::Existing sync branch without open PR; inspect it before deleting or reusing it."
  exit 1
fi
git switch -c "$branch"
if ! git merge --no-ff --no-commit "$upstream"; then
  git rev-parse -q --verify MERGE_HEAD >/dev/null || exit 1
fi

# Only these explicitly fork-owned paths may be resolved wholesale in favor of ours.
# Upstream product code, tests and Compose configuration are never silently discarded.
owned=(
  renovate.json
  COOLIFY-UPDATES.md
  CHANGELOG.md
  .github/workflows/upstream-sync.yml
  .github/workflows/coolify-compatibility.yml
  .github/scripts/sync-upstream.sh
  .github/scripts/merge-compose-versions.py
  .github/tests/coolify-upgrade.sh
  .github/tests/test-upstream-merge.py
  .github/workflows/updatecli.yaml
  .github/dependabot.yml
)
for path in "${owned[@]}"; do
  if git cat-file -e "$ours:$path" 2>/dev/null; then
    git restore --source="$ours" --staged --worktree -- "$path"
  else
    git rm -f --ignore-unmatch -- "$path"
  fi
done

# Version defaults belong to Renovate. Reconcile them independently from upstream
# Compose changes, preserving digest pins and all other non-conflicting changes.
python3 .github/scripts/merge-compose-versions.py "$ours" "$upstream"
git add docker-compose.yml

if [[ -n "$(git diff --name-only --diff-filter=U)" ]]; then
  echo "::error::Unresolved upstream conflicts. No branch or production changes pushed."
  git diff --name-only --diff-filter=U
  exit 1
fi
git diff --cached --check
docker compose config --quiet
git commit -m "chore(upstream): synchronize official Zammad Compose" -m "Upstream: $upstream"
git push origin "HEAD:refs/heads/$branch"
gh pr create --base "$BASE_BRANCH" --head "$branch" \
  --title "chore(upstream): synchronize Zammad Compose" \
  --body "Official upstream commit: $upstream. Fork-owned automation and Renovate image pins preserved. Review all changes and require successful CI before merging with a merge commit (not squash or rebase). No direct production deployment."
