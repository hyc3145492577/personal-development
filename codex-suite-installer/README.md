# Codex Suite Installer

[![Release](https://img.shields.io/github/v/release/hyc3145492577/Codex-Suite-Installer)](https://github.com/hyc3145492577/Codex-Suite-Installer/releases/latest)
[![Platform](https://img.shields.io/badge/platform-Windows%20x64-0078D4)](https://github.com/hyc3145492577/Codex-Suite-Installer)
[![License](https://img.shields.io/badge/license-MIT-green)](LICENSE)

A clean Windows installer for a Codex workspace powered by your own API. Components are downloaded from their **official sources**, verified locally, and never rehosted by this project.

![Codex Suite Installer](docs/installer.png)

## Download

**[Download the latest setup ZIP](https://github.com/hyc3145492577/Codex-Suite-Installer/releases/latest/download/Codex-Suite-Installer-Setup.zip)**  
[Release notes](https://github.com/hyc3145492577/Codex-Suite-Installer/releases/latest) · [SHA-256](https://github.com/hyc3145492577/Codex-Suite-Installer/releases/latest/download/Codex-Suite-Installer-Setup.SHA256.txt)

The setup ZIP is intentionally small. Selected components are downloaded during installation; this public edition is **not an offline installer**.

## Quick start

1. Download and completely extract the setup ZIP.
2. Run **CodexSuiteInstaller.exe**.
3. Select the components you want.
4. Choose **Volcengine Ark Coding Plan** or **Other OpenAI Responses-compatible API**.
5. Enter your API key and click **Start installation**.

Existing Codex configuration is preserved by default. When you explicitly replace it, the previous configuration and all known model-catalog files are backed up first.

## Included sources

| Component | Version or channel |
| --- | --- |
| ChatGPT / Codex Desktop | Latest official OpenAI x64 MSIX |
| Codex CLI | 0.172.0 from npm |
| Node.js | 24.22.3 LTS, official Windows x64 ZIP |
| cc-switch | 4.0.41, official GitHub Release |
| AI Toolkit | 2.2.6, official GitHub Release |
| Clash Verge | 2.5.10, official GitHub Release |
| WebView2 Runtime | Official Microsoft offline installer |

Exact URLs, hashes, and verification rules are documented in [Official Sources](docs/SOURCES.md).

## What the installer does

- Keeps Codex configuration, portable CLI, and user PATH in the current Windows account;
- Requests elevation only for installation steps that require it;
- Checks pinned SHA-256 values for Node.js, AI Toolkit, cc-switch, and Clash Verge;
- Requires valid Authenticode signatures for ChatGPT/Codex Desktop and WebView2;
- Installs Codex CLI with its complete Windows native dependency from npm;
- Preserves existing applications and Codex configuration whenever possible;
- Writes logs without intentionally recording API keys or full credential-bearing URLs.

## What it does not do

- No API keys, ChatGPT sessions, cookies, or user projects are included;
- No Clash subscription or proxy credentials are included;
- No third-party installers are rehosted in this repository or its Releases;
- Clash TUN, Global mode, and subscription settings are not changed automatically;
- Chat Completions-only APIs are not treated as Responses-compatible;
- The installer does not promise compatibility with every Windows image or provider account.

## Requirements

- 64-bit **Windows 10 2004 (build 19041) or later**, or Windows 11;
- Windows PowerShell 5.1 and .NET Framework 4.x;
- Internet access for selected official downloads;
- Administrator approval for machine-level installation steps;
- A valid API account for actual model inference.

See the [User Guide](docs/USER_GUIDE.md) for API configuration, CLI paths, backups, logs, and troubleshooting.

## Build from source

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\src\build-launcher.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File .\src\build-package.ps1
```

The generated launcher is unsigned, so Windows may display **Unknown publisher**. Review `src/Launcher.cs` and the PowerShell scripts, and compare the release ZIP with its published SHA-256.

## Security and third-party software

- [Security Policy](docs/SECURITY.md)
- [Third-Party Notices](docs/THIRD_PARTY_NOTICES.md)
- [Release Validation](docs/RELEASE_CHECKLIST.md)
- [Official Sources](docs/SOURCES.md)

This is an independent, unofficial installer project. OpenAI, Microsoft, Volcengine, and other upstream projects retain their own trademarks, licenses, and terms. The installer scripts and original documentation are available under the [MIT License](LICENSE).
