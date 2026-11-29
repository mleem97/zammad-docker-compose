# Changelog

All notable changes to this fork will be documented in this file.

The format is based on Keep a Changelog.

## [Unreleased]

### Added
- Daily upstream synchronization with narrowly scoped local precedence and conflict rejection.
- Renovate configuration for core image defaults, optional Compose images and GitHub Actions.
- Coolify compatibility checks and disposable persistent redeployment/upgrade smoke tests.
- Setup and maintenance documentation for Git-backed Coolify deployment.

### Changed
- Integrate current official upstream Zammad 7.3.0 and Redis 8.12 recommendations into the candidate, subject to production version checks.
- Use explicit initial image versions from the existing environment examples instead of floating core tags.
- Retain always-pull behavior and existing Coolify networking and volumes.
- Disable the default test's host-port expectation for the internal-only Coolify stack.

### Removed
- Replace upstream Updatecli and Dependabot scheduling with Renovate.
