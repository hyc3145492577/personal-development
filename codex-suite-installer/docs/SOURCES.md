# Official Sources and Verification

This project does not rehost third-party setup binaries. The installer downloads them to the current user's local cache.

| Component | Official download or registry | Verification |
| --- | --- | --- |
| ChatGPT/Codex Desktop | https://persistent.oaistatic.com/codex-app-prod/ChatGPT-x64.msix | Valid Authenticode, `OpenAI.Codex`, x64, minimum Windows build 19041 |
| Codex CLI | https://www.npmjs.com/package/@openai/codex/v/0.172.0 | npm installation followed by `codex --version` |
| Codex Windows native package | https://www.npmjs.com/package/@openai/codex-win32-x64/v/0.172.0 | Installed by npm as the platform optional dependency |
| Node.js 24.22.3 | https://nodejs.org/dist/v24.22.3/node-v24.22.3-win-x64.zip | Pinned SHA-256: `e612af99f626ab415ea225af6bce5c971feb448cb5cae250bb1c3fa50c5f7d9f` |
| Node.js official checksum list | https://nodejs.org/dist/v24.22.3/SHASUMS256.txt | Used during release review |
| cc-switch 4.0.41 | https://github.com/farion1231/cc-switch/releases/download/v4.0.41/CC-Switch-v4.0.41-Windows.msi | Pinned SHA-256: `7d4d7729f69de6469f1a40ae5c4a9fddc93930017feda12b2d5a27dc03997eef` |
| AI Toolkit 2.2.6 | https://github.com/whyfail/AI-Toolkit/releases/download/v2.2.6/AI_Toolkit-2.2.6-Windows-x64.msi | Pinned SHA-256: `58cbcbb8c5f0a71d846f0f8807b5f201742ebc5804da018552413b83456d9738` |
| Clash Verge 2.5.10 | https://github.com/clash-verge-rev/clash-verge-rev/releases/download/v2.5.10/Clash.Verge_2.5.10_x64_fixed_webview2-setup.exe | Pinned SHA-256: `63332fbcba7d29bd5c4cb70e944e60a8053979581db7d95911982a9c28db9fa4` |
| Microsoft WebView2 Runtime | https://go.microsoft.com/fwlink/?linkid=2124701 | Valid Microsoft Authenticode and full publisher check |

## Update policy

Pinned component versions are changed deliberately in source control. ChatGPT Desktop and WebView2 use vendor-maintained current-release URLs and therefore require valid vendor signatures instead of a permanent file hash. Downloaded hashes are logged for auditability.

A failed hash or signature stops that component's installation. The installer never disables TLS verification, SmartScreen, Windows Defender, or certificate stores.

## Related official documentation

- Codex on Windows: https://developers.openai.com/codex/app/windows
- Codex CLI: https://github.com/openai/codex
- WebView2 offline deployment: https://learn.microsoft.com/microsoft-edge/webview2/concepts/distribution#offline-deployment
- Clash Verge source and corresponding tags: https://github.com/clash-verge-rev/clash-verge-rev
