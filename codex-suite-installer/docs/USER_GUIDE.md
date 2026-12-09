# User Guide

## Installation

1. Download `Codex-Suite-Installer-Setup.zip` from the latest Release.
2. Verify its SHA-256 if you want an additional integrity check.
3. Extract the entire ZIP and run `CodexSuiteInstaller.exe`.
4. Select components. Existing installations are detected and preserved.
5. Approve official downloads and any required UAC prompts.

The installer downloads only from the URLs listed in [SOURCES.md](SOURCES.md). It does not download arbitrary package content from this repository.

## Custom API

### Volcengine Ark Coding Plan

- Base URL: `https://ark.cn-beijing.volces.com/api/coding/v3`
- Default model: `ark-code-latest`
- Protocol: OpenAI Responses

Click **Read local DSH Ark credential (optional)** only if you want to reuse an `ARK_API_KEY` already saved by DeepSeek Harness for the same Windows user. The installer does not read it automatically.

### Other providers

Select **Other OpenAI Responses-compatible API** and provide the HTTPS base URL, exact model ID, API key, and reasoning effort. The endpoint must support Codex Responses requests. Chat Completions compatibility alone is insufficient.

For safety, base URLs containing user information, query strings, fragments, or non-HTTPS transport are rejected. Full base URLs are not written to the log; only the host is recorded.

## Existing configuration and backups

Existing Codex configuration is preserved by default. Clear the preservation checkbox only when you intentionally want to replace it.

Backups are created in:

`%LOCALAPPDATA%\CodexSuiteInstaller\backups\<timestamp>`

They include the previous `config.toml` and either of these files when present:

- `cc-switch-model-catalog.json`;
- `offline-model-catalog.json`;
- `suite-model-catalog.json`.

**Backups can contain API keys and must be treated as sensitive data.** Delete old backups securely when they are no longer needed. Do not upload them to GitHub or attach them to issues.

The new model catalog is written as `suite-model-catalog.json` under `%USERPROFILE%\.codex` with an absolute path in `config.toml`.

## Codex CLI

Default installation directory:

`%LOCALAPPDATA%\Programs\CodexSuite`

Open a new terminal and run:

```powershell
codex --version
```

Expected version: `codex-cli 0.172.0`.

You can bypass PATH refresh:

```powershell
& "$env:LOCALAPPDATA%\Programs\CodexSuite\bin\codex.cmd" --version
```

The original user PATH and registry value type are preserved and backed up before a new entry is added. The installer does not modify the system Node.js installation.

## Clash Verge

Clash is optional and contains no subscription. The installer does not enable TUN, Global mode, or system proxy automatically. After importing your own lawful profile, configure those settings in Clash Verge yourself if required.

## Logs

Installation logs are stored in:

`%LOCALAPPDATA%\CodexSuiteInstaller\logs`

API keys are not intentionally logged. Before sharing a log, still review it for private paths, provider hosts, and any application-generated messages.

## Troubleshooting

- **Hash mismatch**: delete the affected file in `%LOCALAPPDATA%\CodexSuiteInstaller\cache` and retry. Do not bypass the check.
- **Signature validation failed**: do not run the downloaded file. Preserve the status and official URL in a non-sensitive issue.
- **MSI 1603**: review the MSI log and UAC result. Machine-level steps require administrator approval.
- **MSI 1618**: wait for another installer to finish.
- **Desktop build unsupported**: use Windows 10 build 19041 or later.
- **Old provider still shown**: close ChatGPT/Codex completely and reopen it after changing configuration.
- **No model response**: check API balance, model ID, Responses support, key validity, and network access.
- **PATH not refreshed**: open a new terminal or sign out and back in.

## Uninstall

This release does not include an automated uninstaller. Remove components through Windows Settings. Remove the portable CLI directory and its PATH entry only if you no longer need them. Keep or delete `.codex`, cc-switch, Clash profiles, logs, and backups deliberately; they may contain personal data and credentials.
