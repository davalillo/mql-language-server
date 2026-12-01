# Release v2.7.4 — cut and distribute

Patch release of the OmniSharp.Extensions 0.19.11 / MediatR [12.4.1, 13.0.0) guard upgrade (PR #236)
and the include-resolution hygiene fix (PR #241), both merged since `v2.7.3` (`95bab48`).
Follows the v2.7.3 release contract (`odd/tasks/release-2.7.3.md`).

## Specs

- **S1** (authorization): «preapra la release 2.7.4» — patch release `v2.7.4` authorized, same scope:
  version bump, changelog, docs, release branch, PR, merge, tag, push.
- **S2** (version): the tag must equal csproj `<Version>`; `build.yml` fails the release otherwise
  ("Tag '$EFFECTIVE_TAG' does not match csproj version"). Target `2.7.4`.
- **S3** (changelog): the existing `## [Unreleased]` block becomes `## [2.7.4] - 2026-12-01`, keeping
  `## [Unreleased]` as the first header (the v2.7.2 and v2.7.3 cuts did exactly this).
- **S4** (docs sync): `README.md`, `README.es.md` and `README.ru.md` carry the published stable version
  and the suite count. The Spanish and Russian READMEs were additionally stale at 1.813 / 1 813: both
  must read 2.7.4 / 1,867 / 1.867 / 1 867 as their section style dictates.
- **S5** (verification before publishing): no release may be cut on a red suite. The local suite CANNOT
  run in this environment (see L2): installed SDK is 10.0.101, `global.json` requires 10.0.203 with
  `rollForward: latestFeature`, which forbids rolling down — `dotnet build`/`dotnet test` exit on the
  SDK declaration. Evidence substitute: the CI `Build and Test` job on `c02156c`, the current tip of
  `main`, must be green.
- **S6** (release content): the release is exactly the three `## [2.7.4]` entries (### Changed: PR #236
  OmniSharp 0.19.11 + MediatR guard; ### Fixed: PR #241 vscode vsce/minimatch; ### Fixed: PR #241
  include-path resolver hygiene) and NOTHING else. #252/#253 are `ci:` changes with no artifact
  impact, so per the CONTRIBUTING rule they get no changelog entry and no release.

## Tasks

- T1 — `odd/tasks/release-2.7.4.md` (this document) — S1 — —
- T2 — csproj `2.7.3` → `2.7.4` (`src/MqlLanguageServer.Server.csproj` line 27) — S2 — —
- T3 — CHANGELOG `## [Unreleased]` → `## [2.7.4] - 2026-12-01` (already cut, verify only) — S3 — —
- T4 — README.en/es/ru sync (stable version 2.7.4 + suite count 1,867) — S4 — —
- T5 — confirm CI `Build and Test` green on `c02156c` (local suite blocked) — S5 — —
- T6 — branch `release/2.7.4`, commit, push, PR (`gh pr create`) — S1 — —
- T7 — merge PR + tag `v2.7.4` on the MERGE COMMIT + push tag — S1, S2 — —
- T8 — release workflow green; six binaries, VSIX, nupkg, `CHECKSUMS.txt` verified — S1 — —

## Log

- **L1** — «preapra la release 2.7.4». Verbatim user request, kept with the user's spelling.
- **L2** — local-suite blocker, observed: installed SDK is 10.0.101
  (`/nix/store/…-dotnet-sdk-10.0.101/share/dotnet/sdk`); `global.json` declares `10.0.203` with
  `rollForward: latestFeature` and `allowPrerelease: false`, which forbids rolling down, so
  `dotnet build -c Release` fails with the SDK declaration:
  "global.json file: /home/guillermo/source/mql-language-server/global.json — Install the [10.0.203]
  .NET SDK or update global.json to match an installed SDK." therefore `dotnet build`/`dotnet test`
  cannot run here; S5 adopts the CI `Build and Test` run on `c02156c` as substitute evidence.
- **L3** — semver reasoning: version decision is **2.7.4 (patch)**, not 2.8.0. Everything under
  `[Unreleased]` is fixes plus an internal dependency upgrade (OmniSharp 0.19.9 → 0.19.11, MediatR
  ceiling moved to the Apache-2.0 [12.4.1, 13.0.0) line). The server is a `PackAsTool` executable with
  no importable public API, so a transitive bump introduces no breaking surface; no new LSP capability,
  CLI flag, config key or code action kind is advertised, so a minor bump is not permitted. The LSP
  3.18 change that widened `Diagnostic.Message` to `StringOrMarkupContent` is absorbed as a plain wire
  string (`ToString()` reads back the message the server writes) — no consumer-visible change. The new
  `global.json` (10.0.203, `rollForward: latestFeature`) affects source builds only, not any published
  artifact. SemVer therefore binds the cut to a patch: last tag `v2.7.3` → `v2.7.4`.
- **L4** — distribution routing: `main` now requires the status checks `Build and Test`, `VS Code
  Extension` and `Analyze (csharp)` (observed via branch protection), so this release MUST go through a
  PR and the tag `v2.7.4` must be created on the MERGE COMMIT — a direct push to `main` would be
  rejected. This supersedes the "push to main then tag" wording in CONTRIBUTING.md step 3. No PR merge
  and no tag creation happened inside this task; both remain with the owner after CI goes green.
