# SKILLS.md — How fox_14.1 Built Successfully on a Free GitHub Runner

Record of everything that made the **OrangeFox fox_14.1** (Android 14)
recovery build complete — and publish **v1.1.0** — on GitHub's free
standard runner, which is far weaker than an Android 14 build wants.

Device: Redmi Pad Pro / POCO Pad (`dizi`) + Redmi Pad Pro 5G / POCO Pad 5G
(`ruan`), unified product `twrp_ruan_dizi`. Recovery is ramdisk-only
(`BOARD_EXCLUDE_KERNEL_FROM_RECOVERY_IMAGE`); kernel comes from the
device's `boot` partition.

---

## 1. Measured runner reality (from build logs, not assumptions)

| Resource | Free runner (measured) |
|---|---|
| RAM | **15 GiB host** (`free -h`: Mem 15Gi, ~14 GiB available) |
| Cores | 4 (`nproc` = 4) |
| Disk | 146 GB total; ~112 GB free after cleanup, ~78 GB free after sync |
| Job timeout | 360 min (workflow `timeout-minutes: 360`) |
| Cost | Free for public repos on standard runners |

Android 14 full-ROM builds need 400 GB disk / 16–64 GB RAM officially.
This project fits because it builds **recovery only** (`adbd recoveryimage`)
from OrangeFox's *minimal* manifest — never a full ROM.

## 2. The winning configuration (exact recipe that produced v1.1.0)

Tree at commit `203415e`, dispatched as:

```bash
gh workflow run build.yml --ref main -f fox_branch=14.1 -f release_version=v1.1.0
```

Run `49070142400` — **all build stages passed**, artifacts uploaded, and
v1.1.0 was published from those artifacts after fixing the publish
permission bug (see §7).

### 2.1 Disk preparation
- `free-disk-space` composite action removes dotnet, Android SDK,
  GHC, Boost, Swift, CodeQL, ghcup → **86 GB → 112 GB free** before sync.
- fox_14.1 minimal-manifest sync ≈ 85 GB claimed, ~34 GB observed
  post-sync disk delta (68 GB used of 146 GB in `df -h` logs).

### 2.2 Memory stack (the core of this document)

Layered, in order of impact:

1. **16 GB swap file** created before compiling
   (`fallocate -l 16G`, `mkswap`, `swapon`) → total virtual memory
   ≈ 15 GiB RAM + 16 GB swap ≈ **31 GB**. Swap was proven engaged
   (`free -h` showed `Swap: 4.0Gi` on the 4 GB attempt; kernel swaps
   before OOM-killing).
2. **`GOMEMLIMIT=5GiB` + `GOGC=50`** exported in the compile stage.
   Soong is a Go binary; `GOMEMLIMIT` (Go 1.19+) caps its heap and
   forces aggressive GC instead of ballooning until the OOM killer
   arrives. This is the single most effective lever for the
   soong-analysis peak.
3. **`-j1` for fox_14.1/16.0** (conditional `J_VAL` in the workflow;
   fox_12.1 keeps `-j4`). One `cc1plus` at a time (~300–500 MB each)
   instead of parallel compilers multiplying peak RAM.
4. **Single `mka` invocation** (an earlier `mka nothing` split was
   tried and **removed**): run 49127660126 proved soong re-analyzes on
   *every* `mka` call (41 min repeated in stage 2b) because the
   requested target set differs — the split paid the peak twice.
   The peak is tamed by items 1–3, not by splitting. `-j2` for
   14.1/16.0 (halves target-compile time vs `-j1`; analysis is a
   single Go process unaffected by `-j`), `-j4` for 12.1.

### 2.3 Granular stages in one job

AOSP builds cannot be split across Actions jobs (85 GB tree can't be
transferred), so stages run sequentially in **one job**, each as its
own workflow step for failure attribution:

```
Sync → Prepare → Verify ccache → Create swap →
Stage 1/3 envsetup+lunch → Stage 2/3 compile → Stage 3/3 verify →
Package → Verify image+zip → Upload artifacts
```

- `mka` is a **shell function** from `build/envsetup.sh`, not a binary.
  Stage scripts are separate processes, so stage 2 must re-source
  envsetup and re-run lunch (the `mka: command not found` failure).
- The 99% kill point in logs (`[99% 1160/1162] … soong_build` copy,
  then `signal: killed` minutes later) is: host bootstrap (Go)
  finished → `soong_build` *runs* the analysis → OOM. Splitting by
  target cannot shrink that peak; only heap-capping + swap can.

### 2.4 ccache inside the source tree

- `CCACHE_DIR=$GITHUB_WORKSPACE/fox/fox_<branch>/.ccache` (inside the
  synced tree). Every outside-tree location (`$RUNNER_TEMP`, `$HOME`,
  workspace root) failed with ccache EROFS temp-file errors under
  ninja, while probe compiles passed — the build's compiles only get a
  writable view of the source tree.
- No `CCACHE_TEMPDIR` override (ccache default `$CCACHE_DIR/tmp`).
- Pre-build probe mirrors ninja (`ccache gcc -MD -MF …` ×2, miss+hit)
  and falls back to `USE_CCACHE=false` for that run if unusable —
  ccache can never break the build, only speed it up.
- Warm effect measured on fox_12.1: build step 42m22s cold → 18m59s
  warm (~558 MB cache). fox_14.1 has its own cache key prefix.

### 2.5 Kernel/vendor prebuilt cache

`actions/cache` for `~/.cache/ruan-recovery` (104 MB) keyed on
`scripts/fetch-prebuilts.sh` + `prebuilt/modules.seed` hashes —
restores pinned noble6 checkouts so Prepare is seconds, not minutes.

### 2.6 Dependency pinning (`deps.lock`)

Every direct-git dependency is checked out at the exact commit in
`deps.lock` (warn-and-fallback if fetch fails, never a hard error):

| Dependency | Pinning point |
|---|---|
| noble6 kernel/device/vendor (6.6) | `scripts/fetch-prebuilts.sh` (`lock_sha` + `try_pin`) |
| OrangeFox sync tooling | `ci/sync-sources.sh` checks out recorded SHA before `orangefox_sync.sh` |
| `sm84xx-common` | `ci/prepare-device.sh` clone + pinned checkout (default branch only) |

`scripts/check-deps.sh` (offline, in CI validate) fails if lock refs
drift from the branch defaults in `ci/config.sh` /
`scripts/fetch-prebuilts.sh`. Regenerate with
`scripts/record-deps.sh`. `PIN_DEPS=0` / `--no-pin` opts out.

## 3. Failure chronology (each run taught one thing)

| Run | Died at | Lesson → Fix |
|---|---|---|
| 48947146844 | lunch, 18s | `BOARD_API_LEVEL must not set manully` → removed manually-set `BOARD_API_LEVEL`/`BOARD_SHIPPING_API_LEVEL`/`SHIPPING_API_LEVEL` from `device.mk`; keep only `PRODUCT_SHIPPING_API_LEVEL` (build system derives the rest) |
| 48948765583 | compile, ~4m | Runner died mid-soong (pre-swap era) |
| 48951554770 | compile, ~31m | Deeper, still OOM |
| 48956445736 | all stages ✅, job stuck | Compile+package+upload all passed; runner hung in post-job cleanup → Publish never ran |
| 48959140334 | stage 2, instant | `mka: command not found` — stage split lost the shell function → re-source envsetup in stage 2 |
| 48965470552 | soong bootstrap, 99% | `signal: killed` at 1160/1162 — analysis peak (+4 GB swap era) |
| 48968910533 | compile | Runner died again |
| 48971820986 | bootstrap end | Reached `cp soong_build` (1161/1162), killed during analysis run |
| **49070142400** | ✅ **success** | **16 GB swap + `GOMEMLIMIT` + split compile + `-j1`** — full build green |
| 49081363978 | publish, instant | `Found 0 artifact(s)` — token lacked `actions:read` (see §7) |
| 49099709219 | compile, 30% | **Disk full** (`No space left on device` runner annotation): 16.0 complete-manifest sync (81 GB) + 20 GB swap + `out/` growth exhausted 146 GB at edge 9485/30830; analysis itself survived (GOMEMLIMIT works) |
| 49127660126 | compile, ~2% of 2b | Stage 2b **re-ran full soong analysis (41 min)** — `mka nothing` split does not skip re-analysis; cancelled by user during target compile |

Pattern: every failure was at a *different* layer (config → lunch →
bootstrap → analysis → cleanup → publish permissions). Fix one layer,
the next reveals itself. Never guess — each fix was verified against
the log line that named it.

## 4. Two-workflow split (build → publish)

Free runners die during/after heavy compiles, so:

- **`build.yml`** — validate → sync → prepare → build stages →
  package → verify → **upload artifacts**. Ends there.
- **`publish-release.yml`** — triggered by `workflow_run: completed`
  (success only), runs on a fresh runner: downloads artifacts from
  the triggering run and creates the GitHub Release.

Publish-side rules learned the hard way:

- Cross-run artifact download needs **`actions: read`** permission
  (without it: silent "Found 0 artifact(s)").
- `download-artifact@v8` **removed the `run-attempt` input** — don't pass it.
- Derive the release tag from the **artifact filename**
  (`…-UNOFFICIAL-<version>-<date>.img`), never from
  `workflow_run.head_branch` — that's `main` for every dispatch
  (the OrangeFox branch is a workflow *input*), which would publish
  14.1 builds under the wrong series.
- Manual recovery path: `workflow_dispatch` with `run_id` input
  re-publishes existing artifacts without rebuilding.

## 5. Branch-aware version series

| OrangeFox branch | Release series |
|---|---|
| 12.1 | `v1.0.x` |
| 14.1 | `v1.1.x` |
| 16.0 | `v1.2.x` |

`ci/next-version.sh <series>` bumps only within the series (starts at
`.0`); `build.yml` prepare maps branch→series and **rejects explicit
versions outside the branch's series**. Tag pushes are exempt (the tag
is the version). Failed runs burn no version — the next attempt
recomputes the same next number.

## 6. Verification gates (don't skip these)

- `ci/verify-image.sh` after packaging, before upload: boot-image
  magic + kernel/ramdisk layout for **both** header families
  (v0–v2: ramdisk @16; v3/v4: ramdisk @12, header_size @36 — fox_12.1
  and fox_14.1 both emit v3+), ≤100 MiB recovery partition, zip
  structure (`recovery.img`, parseable `update-binary`,
  `FLASHAFTERUPDATEV2`). A bad image fails the build instead of
  publishing.
- `tests/run-tests.sh` (9 tests): device matrix, installer zip,
  packaging (img+zip, **no sha256** by design), version series
  isolation, tree+deps consistency, image verification, theme XML,
  canvas bounds + duplicate-page lint, forced-navbar/customization
  removals, decrypt layout, install-page KernelSU.
- Validate workflow on every push: tree checks, deps lock, patch
  applicability (`git apply --stat`), shellcheck, YAML.

## 7. Recovering a publish without rebuilding

Artifacts survive in the build run (14-day retention). If publish
fails after a green build:

```bash
gh run download <build-run-id> --pattern "OrangeFox-*" -D /tmp/artifacts
GH_TOKEN=$(gh auth token) \
ARTIFACT_DIR=/tmp/artifacts/<artifact-name> \
RELEASE_TAG=v1.1.0 RELEASE_TITLE="OrangeFox v1.1.0" \
RELEASE_TARGET=<build-commit-sha> GENERATE_NOTES=true \
bash ./ci/publish-release.sh
```

Or dispatch **Publish release** workflow manually with the run ID
input. (This is exactly how v1.1.0 was published.)

## 8. Reproduce the fox_14.1 build

```bash
# CI (one dispatch; publishes via the follow-up workflow automatically)
gh workflow run build.yml --ref main -f fox_branch=14.1 -f release_version=v1.1.0

# Local (needs ~16 GB RAM, ~120 GB free disk)
git clone https://github.com/isiddharthsarkar/Orangefox-Ruan-Dizi.git
cd Orangefox-Ruan-Dizi
FOX_BRANCH=14.1 ./ci/sync-sources.sh        # ~85 GB
FOX_BRANCH=14.1 ./ci/prepare-device.sh
FOX_BRANCH=14.1 ./ci/build-device.sh        # stages 1-3
FOX_BRANCH=14.1 RUAN_RELEASE_VERSION=v1.1.0 ./ci/package.sh
```

Log evidence of a healthy run (grep these):

```
I: pinned orangefox-sync -> d13bd8f…
I: pinned sm84xx-common -> d73b4a8…
I: applied recovery patch: 0001-…0008-…
Cache restored from key: ccache-ruan_dizi-fox_14.1-…
=== STAGE 2a: bootstrap + soong analysis (mka nothing) ===
I: GOMEMLIMIT=5GiB GOGC=50
```

## 9. Checklist for the next branch bump (16.0 → v1.2.x)

Expect the same classes of failure, in this order:

1. **Build-system manual-var prohibitions** — grep `device.mk` /
   `BoardConfig.mk` for `BOARD_*`/`PRODUCT_*` API/VNDK assignments;
   keep only `PRODUCT_SHIPPING_API_LEVEL` (and re-check
   `PRODUCT_TARGET_VNDK_VERSION` against the new platform).
2. **Lunch combo format** — new codename (`bp2a-eng` fallback already
   in `build-stage-envsetup.sh`/`build-stage-compile.sh`).
3. **Patch context drift** — `patches/recovery/0001–0008` were
   generated against fox_12.1/14.1 sources; re-verify `git apply`
   against the 16.0 tree before expecting green (prepare step fails
   loudly if not).
4. **RAM peak grows** — raise swap (disk permitting) and consider
   lowering `GOMEMLIMIT` to 4GiB; keep `-j1` via the branch-conditional
   `J_VAL` (already `-j1` for anything ≠ 12.1).
5. **Theme overlay drift** — `install.xml`/`customization.xml`/
   `mount.xml` overlays were derived from 12.1 upstream; diff against
   16.0 upstream pages before trusting them.
6. **Version series** — already mapped (16.0 → v1.2.x); first 16.0
   build should dispatch with explicit `release_version=v1.2.0`.
7. **Defaults flip last** — only switch `ci/config.sh` + workflow
   defaults to the new branch *after* one green end-to-end build
   (including publish), then regenerate `deps.lock`
   (`scripts/record-deps.sh`) so `check-deps.sh` stays green.

## 10. fox_16.0 addendum: the disk wall (measured 2026-12-13)

16.0 differs from 14.1 in one decisive way: **there is no minimal
manifest for fox_16.0**. Upstream `orangefox_sync.sh` uses the
complete `OrangeFox/Manifest.git fox_16.0` manifest for BASE_VER=16,
while 12.1/14.1 use minimal-manifest-twrp.

Measured disk budget on the free runner (146 GB total):

| Stage | Disk used | Free |
|---|---|---|
| After free-disk cleanup | 34 GB | 112 GB |
| After fox_16.0 sync+prepare | 115 GB | **31 GB** |
| After 20 GB swap (first attempt) | 131 GB | ~15 GB |
| Compile `out/` growth | fills rest at ~30% of edges | **0 — runner dies (`No space left on device` in runner annotation)** |

Extrapolated `out/` need ≈ 35–50 GB → does not fit even with swap
trimmed to 4 GB and ccache capped at 2 GB (~25 GB budget). fox_16.0
needs a ≥200 GB disk machine (self-hosted runner or local build);
the free runner's binding constraint for 16.0 is **disk, not RAM**
(analysis itself survives: GOMEMLIMIT + swap got through stage 2a,
52 min, before ckati — see failure chronology in §3; the nano-flag
fix `cc39aaa` was the ckati error that surfaced *after* analysis).

## 11. What does *not* work (tested, don't retry)

- ccache outside the source tree (`$RUNNER_TEMP`, `$HOME`, workspace
  root) — EROFS under ninja, probe compiles misleadingly pass.
- `mka` in a fresh shell without re-sourcing envsetup — function lost.
- Direct arithmetic in placement attributes (`y="%var%-190"`) —
  `atoi` truncation; arithmetic evaluates only at variable-load time.
  Use a `<variable>` instead (lint-enforced).
- One workflow build+release — the free runner dies in cleanup after
  heavy compiles; publish must be its own workflow.
- More swap alone beyond ~16 GB — diminishing returns; the Go heap
  cap (`GOMEMLIMIT`) is what actually bounds the analysis peak.
- Full ROMs (LOS/GrapheneOS//e/OS/AOSP) on this runner — 400 GB disk
  and 32–64 GB RAM official requirements; recovery-only minimal
  manifest is the only reason this fits at all.
