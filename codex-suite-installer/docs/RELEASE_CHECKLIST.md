# Release Validation

## Source review

- All user-facing documentation and installer text are in English.
- No third-party setup binaries are committed or uploaded as Release assets.
- No API keys, ChatGPT sessions, cookies, Clash subscriptions, local credential stores, account databases, or user projects are included.
- PowerShell files are parsed on Windows PowerShell 5.1.
- The model catalog template is parsed as JSON.
- The launcher is built with the Windows .NET Framework compiler.
- The GUI is launched and visually inspected.

## Functional checks

- Isolated API generation uses fake credentials only.
- Backup tests use a temporary backup root and inspect the exact returned directory.
- Both known model-catalog filenames are covered by backup tests.
- URLs containing user information, query strings, or fragments are rejected.
- Offline fixture tests exercise Node extraction and Codex CLI execution without network access.
- Existing installation checks do not invoke installers when prerequisites are absent.
- The release ZIP is checked for relative, forward-slash paths and matching SHA-256 content.

## Environment limitations

Validation on one Windows machine does not prove compatibility with every Windows image, endpoint policy, administrator scenario, or API provider. A clean-VM matrix, standard-user UAC variations, and provider-specific online inference remain target-environment acceptance tests.

Report failures with exact error codes and non-sensitive logs instead of bypassing hash, signature, or sandbox protections.
