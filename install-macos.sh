#!/usr/bin/env bash
set -euo pipefail

SITE_ORIGIN="https://ide.colettes.app"
MANIFEST_URL="https://colette-updates.alexleoreeves.workers.dev/distribution.json"

COLETTE_HOME="${COLETTE_HOME:-${HOME}/.colette}"
DOC_DIR="${COLETTE_HOME}/docs"
BIN_DIR="${COLETTE_BIN_DIR:-${HOME}/.local/bin}"
MC_ONLY="${COLETTE_MC_ONLY:-0}"

for arg in "$@"; do
  case "$arg" in
    --mc-only) MC_ONLY=1 ;;
  esac
done

mkdir -p "$DOC_DIR" "$BIN_DIR"

# 1. Write the embedded .mc Sidecar Verification Bridge specification
cat <<'EOF' > "${DOC_DIR}/mc-verification-bridge.md"
# `.mc` Sidecar Verification, Security-Attestation & Optimality Bridge

`.mc` is Colette AI's machine-canonical verification and optimality sidecar language (`core/src/mc_verify/`). It is **not** a replacement for general-purpose languages; it verifies and attests implementations across **all** programming languages (`calc.py ↔ calc.mc`, `auth.ts ↔ auth.mc`, `sort.rs ↔ sort.mc`, `svc.go ↔ svc.mc`, etc.).

## 1. Six Subsystems
1. **Risk-Tiered Router & Skeleton Extractor (`router.rs`)**:
   - **Tier 0 (`Tier0Skip`, 0ms)**: Static assets, styles, comments, generated files, trivial getters/setters.
   - **Tier 1 (`Tier1FastInferred`, <50ms)**: Fast static/effect/resource-leak/unhandled-error checks without AI-written `.mc`.
   - **Tier 2 (`Tier2FullSidecar`)**: Auth, billing, crypto, parsers, hot loops, concurrency, API boundaries, and `@verify`-tagged symbols.
2. **Canonical `.mc` Wire Format & Delta Patch Protocol (`wire.rs`)**:
   - Versioned compact wire format: `MC1|<target>|<policy>` followed by `N|<node_id>|<symbol>|<PH|PP|AP>|<domain>|pre:...|post:...|eff:...|hole:...|cost:...|deps:...`.
   - Authority tiers: `PINNED_HUMAN` (`PH`) and `PINNED_POLICY` (`PP`) are immutable by AI agents (`SPEC_WEAKENING_BLOCKED`), while `AGENT_PROPOSED` (`AP`) tracks AI-generated specs.
   - Atomic delta ops: `add_node`, `upd_post`, `tighten_bound`, `add_eff`, `discharge_hole`.
   - `mc project` renders human-readable Intent Diffs.
3. **Universal Multi-Language Lowering Adapters (`adapters.rs`)**:
   - **Layer 1 (Deep Formal/IR)**: Python, TypeScript/JS, Rust, Go, C, C++, Java, Kotlin, C#, Swift, Zig.
   - **Layer 2 (Structured/Tree-Sitter)**: PHP, Ruby, Dart, Scala, Elixir, Haskell, OCaml, Lua, SQL, Shell/Bash, PowerShell, Solidity, WGSL/GLSL, Protobuf/GraphQL.
   - **Layer 3 (Universal Fallback)**: Any custom/proprietary DSL — lexical/structural extraction; formal obligations are downgraded to `UNKNOWN` (`ADAPTER_PARTIAL` / `UNMODELED_LANG`).
   - **Dynamic/Heterogeneous Accuracy**: `eval`/`exec`, monkey-patching, dynamic reflection/proxies, dynamic imports, unannotated FFI/JNI/cgo, float `NaN`/`-0.0`/`Inf`, and integer overflow hazards are explicitly tracked and never silently marked `PROVED`.
4. **Tiered Proof, Equivalence & Fuzz Engine (`prover.rs`)**:
   - Fast-fail pipeline: Schema/Effect/Leak check → Independent Property Fuzzing & Boundary Oracle Synthesis (with shrunk counterexamples) → Formal Symbolic/Interval Discharge → Bounded Model Checking (`BOUNDED_OK`).
   - Strict status stratification: `PROVED`, `BOUNDED_OK`, `REFUTED`, `UNKNOWN`, `HOLE`.
5. **Optimality & Pareto Cost-Model Verifier (`optimality.rs`)**:
   - `CostVector`: `(time_asym, time_est_us, mem_peak_kb, heap_allocs, io_roundtrips, syscalls, code_branch_depth)`.
   - Evaluates budget ceilings, `DOMINATES` / `DOMINATED` / `PARETO_TRADEOFF` relations, dead branches, hot-loop allocations, and equivalence-preserving optimization gates.
6. **Cryptographic Signed Receipts & Anti-Bypass Hardening (`receipt.rs`)**:
   - Pure-Rust RFC 8032 **Ed25519** signatures over canonical receipt payloads.
   - **TOCTOU Prevention**: Reads and hashes from opened file descriptors (`read_and_hash_fd_pinned`); rejects symlinks and workspace escapes.
   - **Anti-Replay & Cross-File Integrity**: Binds receipts to git HEAD/manifest digest, policy version, and callee contract hashes.
   - **Proof Cache & Training Export**: Content-addressed cache keyed by `(source_sha256, mc_hash, adapter_id, adapter_ver, solver_ver)` + optional `.colette/mc_training_tuples.jsonl` export.

## 2. CLI (`mc` / `colette mc`)
- `mc mc route --file <path>` — Classify risk tier (Tier 0 / Tier 1 / Tier 2)
- `mc mc extract --file <path>` — Generate deterministic `.mc` skeleton contract
- `mc mc verify --file <path> --mc <path.mc>` — Run tiered verification, cost gate, and Ed25519 receipt
- `mc mc patch --mc <path.mc> --op <op> --node <id> ...` — Apply atomic delta patch (blocks `SPEC_WEAKENING_BLOCKED`)
- `mc mc project --mc <path.mc>` — Render human-readable Intent Diff
- `mc mc fuzz --file <path> --mc <path.mc>` — Run property fuzzer & boundary oracle synthesis
- `mc mc receipt --verify <receipt.json>` — Verify Ed25519 signature & TOCTOU hashes
- `mc mc handoff --mc <path.mc>` — Export compact multi-agent handoff card
- `mc mc adapters` — List all 3-layer universal language adapters

## 3. CI/CD Merge Gate
Run `colette mc verify --file <path> --mc <path.mc>`; non-zero exit code (`2`) blocks `REFUTED`, `UNKNOWN` (unless `--allow-unknown`), `HOLE`, or cost budget violations.
EOF

printf 'Installed .mc documentation -> %s/mc-verification-bridge.md\n' "$DOC_DIR"

# 2. Download and install the macOS .mc language binary
arch="$(uname -m)"
if [ "$arch" = "arm64" ] || [ "$arch" = "aarch64" ]; then
  mc_archive="mc-macos-arm64.tar.gz"
else
  mc_archive="mc-macos-x86_64.tar.gz"
fi
mc_url="${SITE_ORIGIN}/bin/${mc_archive}"
tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"' EXIT

printf 'Downloading .mc language runtime from %s...\n' "$mc_url"
if curl -fsSL "$mc_url" -o "${tmp_dir}/${mc_archive}"; then
  tar -xzf "${tmp_dir}/${mc_archive}" -C "$tmp_dir"
  install -m 0755 "${tmp_dir}/colette" "${BIN_DIR}/colette"
  install -m 0755 "${tmp_dir}/mc" "${BIN_DIR}/mc"
  printf 'Installed .mc language binaries -> %s/mc and %s/colette\n' "$BIN_DIR" "$BIN_DIR"
  case ":$PATH:" in
    *":${BIN_DIR}:"*) ;;
    *) printf 'Note: add %s to your PATH: export PATH="%s:$PATH"\n' "$BIN_DIR" "$BIN_DIR" ;;
  esac
else
  printf 'macOS binary archive not yet published at %s.\n' "$mc_url" >&2
fi

# 3. Optionally open Colette IDE desktop DMG if published
if [ "$MC_ONLY" != "1" ] && command -v jq >/dev/null 2>&1; then
  manifest="$(curl --fail --silent --show-error --location "$MANIFEST_URL" 2>/dev/null || true)"
  if [ -n "$manifest" ]; then
    artifact="$(printf '%s' "$manifest" | jq -er '
      select(.product == "Colette IDE") |
      .platforms.macos.downloads[] | select(.filename | endswith(".dmg")) | @base64' | head -n1 || true)"
    if [ -n "$artifact" ]; then
      field() { printf '%s' "$artifact" | base64 -D | jq -er "$1"; }
      filename="$(field '.filename')"
      url="$(field '.url')"
      case "$url" in /download/releases/*) url="https://colette-updates.alexleoreeves.workers.dev$url" ;; esac
      sha="$(field '.sha256')"
      if [[ "$filename" =~ ^[A-Za-z0-9._-]+$ ]] && [[ "$sha" =~ ^[a-fA-F0-9]{64}$ ]] && [[ "$url" == https://colette-updates.alexleoreeves.workers.dev/download/releases/* ]]; then
        mount_point="$tmp_dir/mount"
        mkdir -p "$mount_point"
        artifact_path="$tmp_dir/$filename"
        curl --fail --silent --show-error --location "$url" --output "$artifact_path"
        printf '%s  %s\n' "$sha" "$artifact_path" | shasum -a 256 --check --status
        hdiutil attach "$artifact_path" -mountpoint "$mount_point" -nobrowse -quiet
        open "$mount_point"
        echo "Colette disk image opened. Drag Colette IDE into Applications."
      fi
    fi
  fi
fi

printf 'Done. Run "%s/mc mc adapters" to verify the .mc verification bridge.\n' "$BIN_DIR"
