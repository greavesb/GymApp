# GymApp

A private mobile app for shared gym consistency, guided workouts, and individual lifting progress, collaboratively developed by two people using separate Codex conversations. The first-release direction includes a lightweight shared castle-building experience; deeper game mechanics are deferred.

Status: first-release requirements drafted for review. In-app strength levels and achievements are required; an initial benchmark dataset is available for review and broader coverage remains open. The design proposal includes individual set logging, varied training, Strava and Apple Health integration, and optional sleep and nutrition. A native SwiftUI implementation is available in GymApp.xcodeproj. See BUILDING.md for device signing and integration setup.

## Shared source of truth

- [REQUIREMENTS.md](REQUIREMENTS.md): confirmed scope, open questions, and acceptance criteria.
- [ROADMAP.md](ROADMAP.md): planned work, ownership, dependencies, and handoffs.
- [DECISIONS.md](DECISIONS.md): decisions and their rationale.
- [CHANGELOG.md](CHANGELOG.md): meaningful changes.
- [Benchmark candidate](data/benchmarks/fitnessvolt/README.md): imported data, provenance, coverage gaps, and proposed achievement behavior.
- [AGENTS.md](AGENTS.md): instructions for developers and Codex sessions.
- [BUILDING.md](BUILDING.md) explains how to build, sign, run, and configure the native iPhone app.
- [RELEASE.md](RELEASE.md) compares the native technology options and records signing, installation, and release acceptance.
- [DESIGN.md](DESIGN.md): proposed screens, weekly workout structure, integration behavior, and future scope.

Keep these files current in the same pull request as the work they describe. Chat history is not the shared source of truth.

## Git workflow

1. Fetch `origin`, then start each task from current `origin/main` on a branch named `docs/<owner>/<task>`, `feat/<owner>/<task>`, or `fix/<owner>/<task>`.
2. Each person uses their own clone. Concurrent conversations on the same computer use separate checkouts or Git worktrees; never switch branches underneath another session.
3. Claim a scoped task in ROADMAP.md through a small coordination PR before implementation. Record owner, branch, dependencies, and likely shared-file edits. Coordinate overlapping changes first.
4. Make small commits and open a pull request describing the problem, changes, validation, and unresolved questions. Ask the other person to review.
5. Fetch and merge `origin/main` into the task branch as needed. Resolve conflicts intentionally; preserve both contributors' requirements and decisions. Do not force-push shared branches.
6. After review and applicable checks, squash-merge the PR. Delete the branch only after confirming the work is merged and the checkout is clean.

Recommended repository settings (not configured by these files): protect main, require a pull request and one other-person approval, block force pushes and deletion, and require CI checks once they exist. Availability depends on GitHub plan and repository visibility. Verify that the repository is private; local files do not establish visibility or access controls.

## Secrets and personal data

Never commit credentials, API keys, tokens, signing keys, provisioning files, real workout records, personal identifiers, database exports, or screenshots containing personal information. Use synthetic fixtures. Keep local configuration in ignored files and share secrets through a password manager, not Git or chat. Future server secrets belong in a secret manager; a mobile app cannot safely conceal an embedded server secret.

Before staging, inspect `git status --short` and `git diff`. Stage explicit paths, then inspect `git diff --cached` and `git diff --cached --name-only`. Ignore rules are a safety net, not a guarantee: tracked files and force-added files bypass them. Add secret scanning to local checks and CI when tooling is selected; use GitHub secret protection if available. Do not paste discovered secrets into reviews or logs.

If a secret is committed, revoke/rotate it immediately, then coordinate removal from history and affected clones. Deleting it in a later commit is insufficient.

## Getting started

Open GymApp.xcodeproj in Xcode and select an iPhone simulator. To run on your phone or configure Supabase and Strava, follow [BUILDING.md](BUILDING.md).
