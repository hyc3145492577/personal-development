# Codex Suite Installer 1.0.0

## Highlights

- Initial public English release.
- Installs a custom-API Codex workspace on 64-bit Windows 10 2004+ and Windows 11.
- Downloads every third-party component from its official source; no third-party setup binaries are rehosted.
- Supports Volcengine Ark Coding Plan and other OpenAI Responses-compatible providers.
- Preserves existing Codex configuration by default and backs up configuration plus known model catalogs before replacement.
- Installs Codex CLI 0.172.0 with its Windows native dependency and a portable Node.js 24.22.3 runtime.
- Offers ChatGPT/Codex Desktop, cc-switch, AI Toolkit, Clash Verge, and WebView2 as selectable components.

## Security

- Pinned SHA-256 checks for Node.js, AI Toolkit, cc-switch, and Clash Verge.
- Valid Authenticode checks for ChatGPT Desktop and WebView2.
- No automatic reading of saved DSH credentials.
- No API keys, subscriptions, login sessions, or user projects included.
- Full credential-bearing URLs are rejected and are not written to logs.

## Download

Choose `Codex-Suite-Installer-Setup.zip`, extract it completely, and run `CodexSuiteInstaller.exe`.

This public edition requires internet access for selected official downloads. It is not the privately built full offline bundle.

## Validation

PowerShell parser checks, JSON validation, isolated configuration and backup tests, unsafe URL rejection, offline fixture execution of Codex CLI, read-only installed-state checks, and release-package hash verification are included.

Compatibility still depends on the target Windows environment, API account, and provider policy. Report reproducible issues without sharing credentials.
