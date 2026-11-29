# Changelog

All notable changes to this fork will be documented in this file.

The format is based on Keep a Changelog.

## [Unreleased]

### Added
- Renovate configuration for core image defaults, optional Compose images and GitHub Actions.
- Coolify compatibility checks and disposable persistent redeployment/upgrade smoke tests.
- Setup and maintenance documentation for Git-backed Coolify deployment.

### Changed
- Use explicit initial image versions from the existing environment examples instead of floating core tags.
- Retain always-pull behavior and existing Coolify networking and volumes.
- Disable the default test's host-port expectation for the internal-only Coolify stack.

### Removed
- Replace upstream Updatecli and Dependabot scheduling with Renovate.
