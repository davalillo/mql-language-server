# Release v2.7.5 — cut and distribute

2.7.4 was tagged (`v2.7.4` → `4e05a8d`) but **never published**: the release pipeline's native-ARM
smoke gate rejected the MediatR `12.5.0` floor that PR #240 had introduced, so `Publish all platforms`
was skipped and no GitHub Release, assets or `.nupkg` exist for it. 2.7.5 ships the 2.7.4 content
plus the floor fix (PR #256, `fc94fc5`) and the release-pipeline diagnostics (PRs #255/#257) that
made the failure visible. Follows the v2.7.4 release contract (`odd/tasks/release-2.7.4.md`).

## Specs

- **S1** (authorization): the owner's decision, verbatim — «Mejor cortar 2.7.5, no tocar v2.7.4».
  Cut `v2.7.5`; do not move, delete or re-point the existing `v2.7.4` tag in any way.
- **S2** (version): the tag must equal csproj `<Version>`; `build.yml` fails the release otherwise
  ("Tag '$EFFECTIVE_TAG' does not match csproj version"). Target `2.7.5`.
- **S3** (changelog): the `## [2.7.5] - 2026-12-01` section sits above `## [2.7.4] - 2026-12-01`
  (kept intact, `## [Unreleased]` stays first) and REFERS to the `[2.7.4]` section instead of
  repeating its three long entries, because 2.7.4 was never published — 2.7.5 is the first published
  build of the 2.7.4 content. No entries for #255/#257 (`ci:` changes with no artifact impact).
- **S4** (docs sync): `README.md`, `README.es.md` and `README.ru.md` carry the published stable
  version `2.7.5` (stable / estable / стабильная) and the already-correct suite count `1,867`
  (1.867 Spanish / 1 867 Russian), left untouched.
- **S5** (verification): the decisive proof is the release pipeline's native-ARM and x64 handshakes
  going green — the gate starts the real server and constructs the MediatR pipeline graph, which is
  the only thing that could have caught this defect class. The local suite cannot run here and
  could not catch this class of defect anyway: installed SDK is 10.0.101, `global.json` requires
  10.0.203 with `rollForward: latestFeature` (forbids rolling down), and `Build and Test` builds
  handlers directly without ever building that pipeline graph.
- **S6** (untouched history): `v2.7.4` must be left untouched — no re-tag, no alias, no deletion.

## Tasks

- T1 — `odd/tasks/release-2.7.5.md` (this document) — S1 — —
- T2 — csproj `2.7.4` → `2.7.5` (`src/MqlLanguageServer.Server.csproj` line 27) — S2 — —
- T3 — CHANGELOG `## [2.7.5] - 2026-12-01` section above the untouched `## [2.7.4]` — S3 — —
- T4 — README.en/es/ru sync (stable version 2.7.5; suite count unchanged) — S4 — —
- T5 — release gate: native-ARM smoke + x64 handshake green before publishing — S5 — —
- T6 — confirm `v2.7.4` untouched (no tag operations) — S6 — —

## Log

- **L1** — «Mejor cortar 2.7.5, no tocar v2.7.4». Verbatim owner decision, kept as received.
- **L2** — the failed run: release pipeline run `46645275117` — the native-ARM smoke gate observed
  the server throwing before answering `initialize` with
  `System.MissingMethodException: Method not found: 'System.Threading.Tasks.Task`1<System.__Canon> MediatR.RequestHandlerDelegate`1.Invoke()'`,
  raised from `OmniSharp.Extensions.LanguageServer.Server.Pipelines.ResolveCommandPipeline`2.Handle`,
  followed by `Tried to send request or notification before initialization was completed` and
  `exit code 1`. `Publish all platforms` was skipped: no GitHub Release, no assets, no `.nupkg`.
- **L3** — the sequence of observability work, stated plainly: the original failing run produced no
  stderr of the crashed process itself; PR #255 added the stderr capture for the native-ARM smoke and
  PR #257 (`e4c7b6f`) for the x64 handshake. Only then did the diagnostic re-run show the
  `ResolveCommandPipeline`2.Handle` origin of the `MissingMethodException`. Only the run id of the
  original failure (`46645275117`) is recorded here — where a later re-run id was not confirmed, it
  is deliberately left out rather than invented.
- **L4** — rejected alternative: moving `v2.7.4` (re-tagging it onto `fc94fc5` so the unpublished tag
  would pick up the fix) was proposed and rejected in favour of cutting 2.7.5; the owner chose not to
  touch the existing tag. 2.7.5 therefore intentionally ships the 2.7.4 content plus the floor fix.
- **L5** — 2.7.4 content remains unpublished by design: readers of the `[2.7.4]` changelog section
  get the same code from `[2.7.5]`, which is the version actually on nuget.org and GitHub Releases.
