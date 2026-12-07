# PR Description: {{TASK_ID}}

- **Base Branch**: `<confirm with user, e.g., main or development>`
- **Head Branch**: `<current branch>`

## Summary
<1-3 sentences explaining what this PR does and why.>

## Changes by Layer
### Core / Business Logic
- `<file>`: <what changed>

### API / Contracts / Interfaces
- `<file>`: <what changed>

### Data / Persistence / Config
- `<file>`: <what changed>

### Tests
- `<file>`: <what was tested>

## Verification
- [ ] Build & lint passed (`./scripts/verify_changes.sh`)
- [ ] Unit tests passed (`./scripts/test_coverage.sh`) — Coverage: `<value>`
- [ ] E2E tests passed (see `.ai-workspace/tasks/{{TASK_ID}}/e2e_report.md`)
- [ ] Code review completed; all Blocker/Major findings resolved

## Risks & Rollback Notes
- <Any deployment, migration, env var, or backward-compatibility notes>
