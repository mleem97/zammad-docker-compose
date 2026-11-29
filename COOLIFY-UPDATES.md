# Automated updates with Coolify

This fork uses Mend Renovate instead of the upstream Updatecli and Dependabot schedules.

## One-time setup

1. Before merging the onboarding change, compare **all running image versions** in Coolify with the new Compose defaults. The initial tags come from upstream and the existing .env.dist examples, not a production inventory. Never downgrade Zammad, Elasticsearch or PostgreSQL. Back up the database, application storage and search data as appropriate, and verify recovery.
2. Install the free [Mend Renovate GitHub App](https://github.com/apps/renovate) for this repository only. Renovate itself needs no PAT or Coolify token in GitHub Actions; upstream synchronization needs the separate token below.
3. Protect the default branch: require pull requests, up-to-date branches and successful status checks, especially **Coolify deployment smoke test** and the existing CI checks. Do not allow bypasses for Renovate. Configure this before enabling the app. Renovate uses its own automerge (not GitHub native auto-merge).
4. In Coolify use a Git-backed Docker Compose application tracking the default branch (main after migration) and docker-compose.yml. Enable Deploy on push (webhooks); for an existing Git integration verify its delivery. For a pasted Compose service, first migrate to a Git-backed application without losing the existing volumes.
5. Remove image-version overrides in Coolify only after confirming that the effective versions are compatible. VERSION, IMAGE_REPO, POSTGRES_VERSION, REDIS_VERSION, ELASTICSEARCH_VERSION and MEMCACHE_VERSION override repository defaults. Preserve credentials, FQDN, networking and persistent volumes. Use only zammad-nginx on internal port 8080 (or your configured NGINX_PORT) for the public domain.
6. Review the first digest-pinning PRs and merge only after the checks pass. Once all five core defaults are pinned, PR CI can test an upgrade from the exact previous images on disposable data.

## Policy

- Core image patch and digest updates (except Zammad, which always requires review), plus PostgreSQL 17 minor releases (PostgreSQL's patch/security release numbering), are eligible for Renovate automerge after CI.
- Major changes require explicit approval in the dependency dashboard and manual review; Zammad, Elasticsearch and Redis minor changes also require review. PostgreSQL major upgrades need a planned database migration, never just a tag swap.
- Optional Compose scenarios and GitHub Actions are monitored but require manual merge. Tags without a version can receive digest updates after initial pinning.
- All main services retain pull_policy: always; pinned digests ensure a deployment pulls the exact tested image, rather than arbitrary content behind a mutable tag. The initial onboarding tags are mutable until the first digest PRs merge.
- The GitHub Actions smoke test validates the internal-only deployment, starts the stack, waits for init and HTTP readiness, and verifies a database row and storage file survive a redeployment. When the base has all five digest pins, it also tests upgrading from those images. It cannot reproduce production data, Coolify's generated proxy config or host constraints.
- The daily CI run detects regressions even without a new PR. A failed check blocks protected-branch merging. Coolify deploys only after a successful merge to the default branch, not on every registry push.
- Keep verified off-host backups and monitor Coolify deployments. A successful test does not guarantee a production migration; do not blindly roll back image tags after schema/data migrations.

The .env.dist values are examples, not the source of truth for Renovate. Leave image overrides unset to use the managed Compose defaults.

## Upstream synchronization and single permanent branch

The daily Upstream synchronization workflow fetches official zammad/zammad-docker-compose master, creates a real merge commit on a temporary automation/upstream-sync branch and opens a PR against this fork's current default branch. Renovate manages image pins independently. Only explicitly fork-owned automation files and image version defaults get automatic local precedence. All other unresolved conflicts fail closed. Never use blanket ours/theirs merges. Upstream PRs require manual review, successful tests, a fresh branch and a merge commit (never squash/rebase); review new upstream image recommendations, too.

Configure a repository-scoped fine-grained GitHub token as Actions secret UPSTREAM_SYNC_TOKEN with Contents and Pull requests read/write and Workflows read/write (needed if upstream changes workflows). If fine-grained token access is unavailable, use an appropriately scoped GitHub App installation token instead and adapt the workflow. The token must be permitted to push only temporary branches under the branch rules; it must not bypass production checks. A regular GITHUB_TOKEN cannot reliably trigger downstream PR workflows. Enable Actions on this fork and auto-delete head branches after merge.

After PR #2 has passed CI and been merged **using a merge commit (not squash or rebase, to preserve upstream ancestry)**, rename master to main using GitHub's branch settings. Update the existing Coolify application's Git branch to main and verify webhook delivery without recreating its persistent volumes. Update branch protection/rulesets, required checks and any external references. Only delete old branches after verifying that their tips are contained in main and no deployment tracks them. Renovate and upstream synchronization need temporary PR branches; main remains the only permanent branch.
