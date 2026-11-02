# Installation

**Tier:** [Beginner](Tier-Legend)

This page covers the five ways to install qsv. For the absolute fastest path, **download a prebuilt binary** (Option 1). For a graphical alternative, see **[qsv pro](qsv-pro-Spotlight)**.

> [!NOTE]
> **Looking for the MCP server or Claude Cowork plugin?** Those are separate installations described in the [qsv MCP Server Getting Started guide](https://github.com/dathere/qsv/blob/master/.claude/skills/docs/guides/START_HERE.md). See also [MCP Server](MCP-Server) and [Claude Cowork Plugin](Claude-Cowork-Plugin).

> [!TIP]
> **Running qsv from Python?** Use **[qsv-client](https://github.com/dathere/qsv-client)** (`pip install qsv-client`). It stops qsv and every process qsv started on a timeout, raises typed exceptions instead of making you parse stderr, and reports the installed binary's version, features and commands. It has sync and asyncio clients and no runtime dependencies. qsv itself is not bundled: install qsv 25.0.0 or later with one of the options below.

## Option 0 — qsv pro (GUI)

Prefer a graphical interface? **[qsv pro](https://qsvpro.dathere.com)** is the GUI companion to qsv: drop a spreadsheet and explore it interactively. Available for Windows, macOS, and Linux. See [qsv pro Spotlight](qsv-pro-Spotlight) for what it adds over the CLI.

Download: [Windows](https://qsv.dathere.com/download/qsv-pro/windows) · [macOS](https://qsv.dathere.com/download/qsv-pro/macos) · [Linux (deb)](https://qsv.dathere.com/download/qsv-pro/linux-deb) · [Linux (rpm)](https://qsv.dathere.com/download/qsv-pro/linux-rpm) · [Linux (AppImage)](https://qsv.dathere.com/download/qsv-pro/linux-appimage)

## Option 1 — Prebuilt binaries (fastest)

Full-featured prebuilt binaries for Linux, macOS, and Windows ship with every release. They include all features except Python (use `qsvpy*` variants for Python).

The macOS Apple Silicon, Linux x86_64 (GNU), Linux ARM64 (GNU) and Windows x86_64 (MSVC) prebuilts are **Profile-Guided-Optimization (PGO)** tuned for extra performance out of the box (since **21.1.0**) — no action required. (The 24.0.0 Apple Silicon build was the exception, shipped without PGO; it is restored in 25.0.0.) Apple Silicon, Windows on ARM, IBM Power (ppc64le) and IBM Z (s390x) prebuilts also have CPU optimizations enabled (`target-cpu=native`); x86_64 prebuilts target `x86-64-v3` ([see below](#sigill-illegal-instruction-on-x86_64)). Releases also include binaries built with [Rust nightly](https://github.com/dathere/qsv/blob/master/docs/PERFORMANCE.md#nightly-release-builds). See [Performance Tuning → PGO-optimized prebuilt binaries](Performance-Tuning#pgo-optimized-prebuilt-binaries).

As of **22.0.1**, the prebuilt binaries also include the new [`viz`](Visualization) command (with static PNG/SVG/PDF export), across the little-endian targets — including the portable and `qsvpy*` builds, which previously shipped a narrower feature set than their release notes implied. See [Binary Variants](Binary-Variants).

Download from the [latest release](https://github.com/dathere/qsv/releases/latest), or get your platform's ZIP directly: [Linux x86_64 GNU](https://qsv.dathere.com/download/linux-x86_64-gnu) · [Linux AArch64 GNU](https://qsv.dathere.com/download/linux-aarch64-gnu) · [Linux x86_64 MUSL](https://qsv.dathere.com/download/linux-x86_64-musl) · [Linux PowerPC64 LE](https://qsv.dathere.com/download/linux-powerpc64le-gnu) · [macOS (Apple Silicon)](https://qsv.dathere.com/download/macos-silicon) · [Windows MSVC](https://qsv.dathere.com/download/windows-msvc) · [Windows AArch64 MSVC](https://qsv.dathere.com/download/windows-aarch64-msvc) · [Windows GNU](https://qsv.dathere.com/download/windows-gnu)

### Platform-specific notes

**macOS** — binaries are signed with an ad-hoc signature. The first time you run qsv, macOS may quarantine it. Remove the quarantine attribute:

```bash
# Replace qsv with qsvmcp, qsvlite, qsvdp or qsvpy* if installing those variants
sudo xattr -d com.apple.quarantine qsv
```

Alternatively, use [Gatekeeper settings](https://support.apple.com/en-us/HT202491) to allow the binary.

**Windows** — A one-click **MSI Easy Installer** is available. Download [`qsv-easy-installer_1.1.2_x64_en-US.msi`](https://github.com/dathere/qsv-easy-windows-installer/releases/download/v1.1.2/qsv-easy-installer_1.1.2_x64_en-US.msi) ([all releases](https://github.com/dathere/qsv-easy-windows-installer/releases)) and run it, then click **Install qsv** inside the installer. It downloads the latest `qsv` and adds it to your `PATH`.

> [!IMPORTANT]
> **Upgrade the Easy Installer to v1.1.2 or later _before_ updating qsv to 23.0.1 or later — then confirm with `qsv --version`.**
>
> Installer versions **at or below v1.1.1** extract a hardcoded `qsvp.exe`, the [portable binary that is no longer published](Binary-Variants#portable-subvariants--retired-in-2201). Because the installer's update path returns no error, it shows you a **"Successfully installed qsv"** message regardless.
>
> The symptom is not a crash but an **absence**: `qsv` goes missing from your `PATH`, or silently stays at its old version. If that already happened, install v1.1.2+ and re-run it, or [download the `x86_64-pc-windows-msvc` archive](https://github.com/dathere/qsv/releases/latest) and extract `qsv.exe` yourself.

**Windows on ARM** — besides `aarch64-pc-windows-msvc`, [24.0.0](https://github.com/dathere/qsv/releases/tag/24.0.0) adds `aarch64-pc-windows-gnullvm`, which links libunwind/libc++ statically and needs only Windows system DLLs.

**Linux** — pick the variant matching your libc:
- `linux-x86_64-gnu` — most distros (Ubuntu, Debian, Fedora, Arch)
- `linux-x86_64-musl` — Alpine, Void Linux, statically-linked deployments. Note that the `luau` feature is not available in musl builds (see [Troubleshooting](Troubleshooting))
- `linux-aarch64-gnu` — ARM64 Linux (Raspberry Pi 4/5, AWS Graviton, Apple Silicon under Linux)
- `linux-aarch64-musl` — ARM64 Alpine / static deployments (**new in [24.0.0](https://github.com/dathere/qsv/releases/tag/24.0.0)**; reduced feature set like x86_64 musl, and no `qsvdp`/`qsvmcp`)
- `linux-powerpc64le-gnu` — IBM Power servers (CPU optimizations enabled)
- `s390x-unknown-linux-gnu` — IBM Z mainframes (CPU optimizations enabled; from the [releases page](https://github.com/dathere/qsv/releases/latest))

### SIGILL ("Illegal instruction") on x86_64?

> [!WARNING]
> **Breaking in [24.0.0](https://github.com/dathere/qsv/releases/tag/24.0.0): x86_64 prebuilts require a CPU with AVX2, FMA and BMI1/BMI2** ([`x86-64-v3`](https://en.wikipedia.org/wiki/X86-64#Microarchitecture_levels), [#4649](https://github.com/dathere/qsv/issues/4649)). This covers `qsv`, `qsvlite`, `qsvmcp` and `qsvpy*` on Linux (gnu and musl) and Windows (msvc and gnu), plus the Debian package and the MCPB bundle. **`qsvdp` is exempt** and stays on the portable baseline, because DataPusher+ servers often run on VMs without AVX2. aarch64, ppc64le and s390x prebuilts are unchanged.
>
> Intel Haswell (2013) / AMD Excavator (2015) and newer qualify, **but not every newer machine does**: Intel Pentium/Celeron/Atom parts up to ~2020, and VMs with a conservative CPU model (QEMU/Proxmox `kvm64`/`qemu64`), lack AVX2. Check with `grep -o avx2 /proc/cpuinfo | head -1`; no output means no AVX2. On such a CPU those prebuilts die with `Illegal instruction` — that is expected, not a bug.
>
> **Do not run `qsv --update` on a non-AVX2 CPU.** It installs a binary that cannot run, and so cannot update itself back. If that already happened, re-download a 23.0.x release from the [releases page](https://github.com/dathere/qsv/releases), or build from source (below), which still defaults to the portable baseline:

```bash
cargo install qsv --locked --features all_features
```

Apple Silicon, Windows-on-ARM, IBM Power, and IBM Z mainframe builds always have CPU optimizations enabled (no SIGILL risk).

> [!NOTE]
> **The `p`-suffixed "portable" binaries (`qsvp`, `qsvplite`, `qsvpdp`, `qsvpmcp`) were retired in 22.0.1** and are no longer in any release archive. Through 23.0.x the regular x86_64 prebuilts targeted the baseline instruction set, so they were equally portable; from 24.0.0 the AVX2 requirement above applies instead. See [Binary Variants](Binary-Variants#portable-subvariants--retired-in-2201).

### Verifying the integrity of prebuilt binaries

All prebuilt zip archives are signed with [zipsign](https://github.com/Kijewski/zipsign):

```bash
# Install zipsign (once)
cargo install zipsign

# Download the qsv-zipsign-public.key from
#   https://github.com/dathere/qsv/raw/master/src/qsv-zipsign-public.key
# Then verify
zipsign verify zip qsv-<version>-<target>.zip qsv-zipsign-public.key
```

### Self-update

Prebuilt binaries include the `self_update` feature, so you can update in place:

```bash
qsv --update
```

`self_update` fetches only from [the official releases page](https://github.com/dathere/qsv/releases) and verifies the zipsign signature automatically.

> [!WARNING]
> **From [24.0.0](https://github.com/dathere/qsv/releases/tag/24.0.0), x86_64 prebuilts require AVX2** ([details](Installation#sigill-illegal-instruction-on-x86_64)). **On an x86_64 CPU without AVX2, don't `qsv --update` to 24.0.0 or later** — it installs a binary that can't run, and so can't update itself back. Check first with `grep -o avx2 /proc/cpuinfo | head -1`.

Running bare `qsv` with no command also does a **background check** for a newer release. That check is **throttled to twice a month** — a timestamp in the qsv cache directory (`QSV_CACHE_DIR`, else `~/.qsv-cache`) records the last check, so day-to-day use doesn't hit the network. Set [`QSV_NO_UPDATE=1`](Environment-Variables) to opt out entirely; the opt-out is honored before the cache directory is even touched.

## Option 2 — Package managers

[![Packaging status](https://repology.org/badge/vertical-allrepos/qsv.svg)](https://repology.org/project/qsv/versions)

```bash
# Arch Linux (Extra)
pacman -S qsv

# Homebrew (macOS / Linux)
brew install qsv

# MacPorts (macOS)
sudo port install qsv

# Mise (Linux / macOS / Windows)
mise use -g qsv@latest

# Nixpkgs (Linux / macOS)
nix-shell -p qsv

# Scoop (Windows)
scoop install qsv

# Void Linux
sudo xbps-install qsv

# Conda-forge
conda install conda-forge::qsv
```

**Heads up:** these distributions are maintained by volunteers and enable different feature sets. For example, Homebrew enables only the `apply`, `fetch`, `foreach`, `geocode`, `lens`, `luau` and `to` features, but it does install shell completion for `bash`, `fish` and `zsh` automatically. Run `qsv --version` to see which features are enabled in your install ([more info](https://github.com/dathere/qsv/blob/master/docs/PERFORMANCE.md#version-details)). datHere loosely collaborates with the package maintainers, but these packages are maintained by third parties.

### Debian / Ubuntu via datHere APT repo

datHere maintains a Debian package for the latest Ubuntu LTS (x86_64):

```bash
wget -O - https://dathere.github.io/qsv-deb-releases/qsv-deb.gpg \
  | sudo gpg --dearmor -o /usr/share/keyrings/qsv-deb.gpg
echo "deb [signed-by=/usr/share/keyrings/qsv-deb.gpg] https://dathere.github.io/qsv-deb-releases ./" \
  | sudo tee /etc/apt/sources.list.d/qsv.list
sudo apt update
sudo apt install qsv
```

> [!NOTE]
> **Since [24.0.0](https://github.com/dathere/qsv/releases/tag/24.0.0),** the `qsv` Debian package is built for `x86-64-v3` and requires AVX2 (see [above](#sigill-illegal-instruction-on-x86_64)). The `qsvdp` package stays on the portable baseline.

## Option 3 — Cargo install (`cargo install qsv`)

If you have Rust installed:

```bash
cargo install qsv --locked --features all_features
```

This builds from crates.io. It's slower than downloading the prebuilt binary and lacks `self_update`. It targets the portable baseline by default, so it runs on x86_64 CPUs without AVX2; add `CARGO_BUILD_RUSTFLAGS='-C target-cpu=native'` for a binary tuned to your exact CPU.

## Option 4 — Compile from source

```bash
git clone https://github.com/dathere/qsv.git
cd qsv

# Full-featured
cargo build --release --locked --bin qsv -F all_features

# All CPU optimizations for your CPU (non-portable binary)
CARGO_BUILD_RUSTFLAGS='-C target-cpu=native' \
  cargo build --release --locked --bin qsv -F all_features

# Only the features you need (smaller binary)
cargo build --release --locked --bin qsv -F feature_capable,fetch,foreach
```

Other variants:

```bash
cargo build --release --locked --bin qsvmcp -F qsvmcp        # MCP server
cargo build --release --locked --bin qsvlite -F lite         # ~16% size, xsv-compatible
cargo build --release --locked --bin qsvdp   -F datapusher_plus
```

The compiled binary lands in `./target/release/`. See [Binary Variants](Binary-Variants) for when to pick each variant, and [Performance Tuning](Performance-Tuning) for nightly builds.

You'll need a C linker:
- **Ubuntu/Debian:** `sudo apt install build-essential`
- **macOS:** `xcode-select --install`
- **Windows:** Visual Studio 2022 with the "Desktop Development with C++" workload, the Windows SDK, and the English language pack

The `feature_capable`, `qsvmcp`, `lite`, and `datapusher_plus` features are **mutually exclusive** — see [`docs/FEATURES.md`](https://github.com/dathere/qsv/blob/master/docs/FEATURES.md) for the full feature flag matrix.

## Tool definitions

`qsv` and `qsvmcp` can describe their own commands in machine-readable form for agents and other tools, generated from the installed binary's usage text so they always match its version and feature set:

```bash
qsv stats --help --format json        # one command's JSON tool definition
qsv stats --help --format md          # its help as Markdown
qsv --export-tool-definitions defs    # all installed commands, plus a manifest.json
```

See [AI & Documentation](AI-and-Documentation#machine-readable-command-definitions) for details.

## Shell completion

qsv supports completion in `bash`, `zsh`, `powershell`, `fish`, `nushell`, `fig`, and `elvish`. Download the script for your shell — [bash](https://qsv.dathere.com/download/bash-shell) · [zsh](https://qsv.dathere.com/download/zsh-shell) · [PowerShell](https://qsv.dathere.com/download/powershell-shell) · [fish](https://qsv.dathere.com/download/fish-shell) · [nushell](https://qsv.dathere.com/download/nushell-shell) · [fig](https://qsv.dathere.com/download/fig-shell) · [elvish](https://qsv.dathere.com/download/elvish-shell) — or, for Bash, follow the step-by-step tutorial at [100.dathere.com](https://100.dathere.com/exercises-setup.html#optional-set-up-qsv-completions).

To customize completions, see [`contrib/completions/README.md`](https://github.com/dathere/qsv/blob/master/contrib/completions/README.md).

## Verify the install

```bash
qsv --version
qsv --list      # shows all available commands
```

You're ready! Next:

- **[Getting Started](Getting-Started)** — first commands against a real 2.7M-row dataset
- **[Binary Variants](Binary-Variants)** — qsv vs qsvlite vs qsvdp vs qsvmcp
- **[Troubleshooting](Troubleshooting)** — Gatekeeper, SIGILL, UTF-8, and other gotchas

## See also

- [README installation section](https://github.com/dathere/qsv/blob/master/README.md#installation-options) — source of truth
- [`docs/FEATURES.md`](https://github.com/dathere/qsv/blob/master/docs/FEATURES.md) — feature flag matrix
- [Binary Variants](Binary-Variants)
- [Troubleshooting](Troubleshooting)
- [qsv pro Spotlight](qsv-pro-Spotlight)
