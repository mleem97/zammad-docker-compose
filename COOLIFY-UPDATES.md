# Automated updates with Coolify

This fork uses Mend Renovate instead of the upstream Updatecli and Dependabot schedules.

## One-time setup

1. Before merging the onboarding change, compare **all running image versions** in Coolify with the new Compose defaults. The initial tags come from the existing .env.dist examples, not a production inventory. Never downgrade Zammad, Elasticsearch or PostgreSQL. Back up the database, application storage and search data as appropriate, and verify recovery.
2. Install the free [Mend Renovate GitHub App](https://github.com/apps/renovate) for this repository only. No PAT or Coolify token is needed in GitHub Actions.
3. Protect master: require pull requests, up-to-date branches and successful status checks, especially **Coolify deployment smoke test** and the existing CI checks. Do not allow bypasses for Renovate. Configure this before enabling the app. Renovate uses its own automerge (not GitHub native auto-merge).
4. In Coolify use a Git-backed Docker Compose application tracking master and docker-compose.yml. Enable Deploy on push (webhooks); for an existing Git integration verify its delivery. For a pasted Compose service, first migrate to a Git-backed application without losing the existing volumes.
5. Remove image-version overrides in Coolify only after confirming that the effective versions are compatible. VERSION, IMAGE_REPO, POSTGRES_VERSION, REDIS_VERSION, ELASTICSEARCH_VERSION and MEMCACHE_VERSION override repository defaults. Preserve credentials, FQDN, networking and persistent volumes. Use only zammad-nginx on internal port 8080 (or your configured NGINX_PORT) for the public domain.
6. Review the first digest-pinning PRs and merge only after the checks pass. Once all five core defaults are pinned, PR CI can test an upgrade from the exact previous images on disposable data.

## Policy

- Core image patch and digest updates, plus PostgreSQL 17 minor releases (PostgreSQL's patch/security release numbering), are eligible for Renovate automerge after CI.
- Major changes require explicit approval in the dependency dashboard and manual review; Zammad, Elasticsearch and Redis minor changes also require review. PostgreSQL major upgrades need a planned database migration, never just a tag swap.
- Optional Compose scenarios and GitHub Actions are monitored but require manual merge. Tags without a version can receive digest updates after initial pinning.
- All main services retain pull_policy: always; pinned digests ensure a deployment pulls the exact tested image, rather than arbitrary content behind a mutable tag. The initial onboarding tags are mutable until the first digest PRs merge.
- The GitHub Actions smoke test validates the internal-only deployment, starts the stack, waits for init and HTTP readiness, and verifies a database row and storage file survive a redeployment. When the base has all five digest pins, it also tests upgrading from those images. It cannot reproduce production data, Coolify's generated proxy config or host constraints.
- The daily CI run detects regressions even without a new PR. A failed check blocks protected-branch merging. Coolify deploys only after a successful merge to master, not on every registry push.
- Keep verified off-host backups and monitor Coolify deployments. A successful test does not guarantee a production migration; do not blindly roll back image tags after schema/data migrations.

The .env.dist values are examples, not the source of truth for Renovate. Leave image overrides unset to use the managed Compose defaults.
