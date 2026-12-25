# Install OpenCode External Plugins and Skills (manual / non-bunx)

## Installation Instructions
Some OpenCode skills and plugins do not use `bunx skills` and must be installed manually.

### Using `opencode plugin add` (for plugins)
```bash
opencode plugin add https://github.com/owner/plugin-repo.git
```

### Manual installation (local skills)
Clone the skill repository into `/home/aKqir24/.agents/skills/`:

```bash
git clone https://github.com/owner/skill-repo.git .agents/skills/skill-name
```

## Considerations
1. **Plugin vs Skill**: Plugins typically extend OpenCode's runtime capabilities (file operations, tooling, etc.) while skills provide reusable prompt/agent patterns.
2. **Compatibility**: Not all local skills are compatible with `bunx skills` - some are "untracked/local" and were installed manually or are legacy.
3. **Referencing**: After installation, ensure the plugin's or skill's `SKILL.md` is readable and its commands are available in the OpenCode command palette.
4. **Updates**: Re-run `opencode plugin add` with the same repo to update plugins, or `git pull` for manually installed local skills.

## External Plugins and Skills (non-bunx)
From the local skills directory (`/home/aKqir24/.agents/skills/`), the following 8 skills are "local/untracked" (installed manually, not via `bunx`):

- **chief-of-staff**: Staff delegation and wiki management
- **i-have-adhd**: ADHD-friendly output formatting
- **impeccable**: Frontend design audit and polishing
- **karpathy-guidelines**: LLM coding best practices
- **m3e**: Material Design 3 Expressive UI tooling
- **m3-expressive**: Material 3 Expressive styling
- **material-design-3-ui**: M3 UI design patterns
- **setup-pre-commit**: Pre-commit hook setup

These can be referenced in `.agents/skills/AGENTS.md` or loaded directly from their directories.

Additionally, plugin installation uses `opencode plugin add <package>` for npm registry or Git package specifiers.

## Adding to the Skills List
After installing a plugin or local skill, you may add its repository URL to the appropriate documentation file, or keep it referenced locally within `.agents/skills/AGENTS.md`.

## Full List of Local/Untracked Skills
For reference, here are all skills installed manually in `.agents/skills/` (not managed by `bunx`):

| Skill | Purpose |
|---|---|
| chief-of-staff | Staff delegation and wiki management |
| i-have-adhd | ADHD-friendly output formatting |
| impeccable | Frontend design audit and polishing |
| karpathy-guidelines | LLM coding best practices |
| m3e | Material Design 3 Expressive UI tooling |
| m3-expressive | Material 3 Expressive styling |
| material-design-3-ui | M3 UI design patterns |
| setup-pre-commit | Pre-commit hook setup |
