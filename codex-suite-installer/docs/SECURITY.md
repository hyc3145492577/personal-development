# Security Policy

## Download trust

Download releases only from:

https://github.com/hyc3145492577/Codex-Suite-Installer/releases

The setup ZIP contains original installer source and the small custom launcher, not third-party setup binaries. A SHA-256 file is supplied for corruption detection. Because the ZIP and checksum are hosted in the same Release, the checksum does not protect against a compromised Release account or both assets being replaced together. Review the source and release provenance for stronger assurance.

## Official component downloads

Components are fetched over HTTPS from the official sources listed in `docs/SOURCES.md`.

- Pinned SHA-256 checks protect Node.js, AI Toolkit, cc-switch, and Clash Verge.
- Valid Authenticode checks protect ChatGPT Desktop and WebView2.
- Codex CLI is installed from npm and checked by executing `codex --version`.

The installer does not disable TLS verification, SmartScreen, Defender, or certificate stores.

## Credential handling

Do not publish API keys, ChatGPT sessions, browser cookies, Clash profiles, `.dsh` credentials, `auth.json`, `.codex`, `.cc-switch` databases, logs, or backup directories.

The local DSH Ark credential is read only after an explicit button click. It is placed in a masked field and is not intentionally logged. Codex and its backups still require local credentials for unattended use; protect those directories as sensitive data.

## Reporting a vulnerability

Use a private GitHub Security Advisory when available. Otherwise, create a minimal public issue without secrets and request a private channel.

Include the release version, Windows build, reproduction steps, exact error code, and whether network access is required. Redact API keys, tokens, cookies, subscription URLs, and credential-bearing configuration before submitting anything.

## Supported versions

Only the latest release receives installer and packaging fixes. Third-party components have their own support and update policies.
