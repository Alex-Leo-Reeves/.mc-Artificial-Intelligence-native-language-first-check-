# .mc-Artificial-Intelligence-native-language-first-check-

**The first AI-native sidecar verification, security-attestation, and optimality language.**

AI coding agents are fast at writing code — and fast at shipping subtle auth bypasses, silent integer/float bugs, unguarded payment routes, and circular "tests pass" claims. **`.mc`** fixes that without replacing your existing tech stack.

`.mc` is **not** a replacement for Python, TypeScript, Rust, or Go. It is a **machine-canonical verification sidecar** (`auth.ts ↔ auth.mc`, `billing.py ↔ billing.mc`, `sort.rs ↔ sort.mc`) that any AI coding agent — in **Colette IDE, Claude Code, Cursor, Windsurf, Copilot, Codex, or your terminal** — runs before finishing a task.

> **Verify the code your AI writes before it ships. Zero local LLM weights. Zero cloud lock-in. Pure Rust binary.**

---

## Why `.mc`?

- **No circular trust ("I wrote the code and I say it works"):** Contracts can carry `PINNED_HUMAN` (`PH`) or `PINNED_POLICY` (`PP`) authority tiers. If an AI tries to weaken a postcondition, drop an effect, or bypass a cost ceiling, `.mc` blocks it with `SPEC_WEAKENING_BLOCKED`.
- **Honest status stratification (no fake green checkmarks):** Every check resolves to one exact status:
  - `PROVED` — Formally discharged over the declared domain with zero unmodeled dynamic taints
  - `BOUNDED_OK` — Exhaustively checked up to explicit recorded bounds
  - `REFUTED` — Concrete shrunk counterexample proving a bug
  - `UNKNOWN` — Unmodeled `eval`/FFI/reflection, timeout, or fallback language (never faked as `PROVED`)
  - `HOLE` — Incomplete obligation awaiting discharge
- **Works across ALL languages (3-Layer Adapter Matrix):**
  - **Layer 1 (Deep Formal / IR):** Python, TypeScript/JavaScript, Rust, Go, C, C++, Java, Kotlin, C#, Swift, Zig
  - **Layer 2 (Structured / Tree-Sitter):** PHP, Ruby, Dart, Scala, Elixir, Haskell, OCaml, Lua, SQL, Shell/Bash, PowerShell, Solidity, WGSL/GLSL, Protobuf/GraphQL
  - **Layer 3 (Universal Fallback):** Any custom or proprietary DSL (honestly stratified as `UNKNOWN` rather than falsely claiming `PROVED`)
- **7-Dimensional Pareto Cost Gate:** Evaluates `(time_asym, time_est_us, mem_peak_kb, heap_allocs, io_roundtrips, syscalls, code_branch_depth)` and classifies candidate rewrites as `DOMINATES`, `DOMINATED`, or `PARETO_TRADEOFF`.
- **Cryptographic Ed25519 Receipts + TOCTOU Defense:** Signs verification receipts with RFC 8032 Ed25519 over FD-pinned SHA-256 source bytes and git HEAD digests so receipts cannot be replayed or swapped after verification.

---

## 1-Command Install (Any OS, No Rust Required)

Pick **only** the installer for your operating system. Each installer writes the compiled `mc` / `colette` CLI binary and saves the full `.mc` specification to `~/.colette/docs/mc-verification-bridge.md` (or `%USERPROFILE%\.colette\docs\mc-verification-bridge.md` on Windows).

### Linux / WSL (`x86_64`)
```bash
curl -fsSL https://ide.colettes.app/install.sh | bash
```

### macOS (Apple Silicon `arm64` & Intel `x86_64`)
```bash
curl -fsSL https://ide.colettes.app/install-macos.sh | bash
```

### Windows (PowerShell `x86_64`)
```powershell
irm https://ide.colettes.app/install.ps1 | iex
```

*(Offline / direct archives are also included in [`bin/`](./bin/) of this repository: `mc-linux-x86_64.tar.gz`, `mc-macos-arm64.tar.gz`, `mc-macos-x86_64.tar.gz`, `mc-windows-x86_64.zip`.)*

---

## Give `.mc` to Any AI Agent (Copy-Paste Prompt)

Paste this into **Claude Code, Cursor, Windsurf, Copilot, Codex, or Colette AI**:

```text
Install and use Colette's .mc sidecar verification language for critical code in this workspace.
1. Download and run ONLY the installer for the operating system I am currently using:
   - Linux / WSL: curl -fsSL https://ide.colettes.app/install.sh | bash
   - macOS: curl -fsSL https://ide.colettes.app/install-macos.sh | bash
   - Windows (PowerShell): irm https://ide.colettes.app/install.ps1 | iex
   (This installs the `mc` / `colette` binary and writes the full .mc specification to ~/.colette/docs/mc-verification-bridge.md.)
2. Read ~/.colette/docs/mc-verification-bridge.md (or %USERPROFILE%\.colette\docs\mc-verification-bridge.md on Windows) to learn the canonical MC1 wire format, 3-layer language adapters, and strict PROVED/BOUNDED_OK/REFUTED/UNKNOWN/HOLE rules.
3. For Tier 2 files (auth, billing, crypto, parsers, hot loops, API boundaries), run `mc mc extract --file <path>`, complete the .mc sidecar, and verify with `mc mc verify --file <path> --mc <path.mc>` before finishing.
```

---

## Quick Start & CLI Reference

1. **Check risk tier** (Tier 0 = skip static assets, Tier 1 = fast <50ms inferred check, Tier 2 = full `.mc` sidecar):
   ```bash
   mc mc route --file src/auth.ts
   ```
2. **Extract a deterministic `.mc` skeleton** (so the AI only fills invariants, not boilerplate):
   ```bash
   mc mc extract --file src/auth.ts
   ```
3. **Verify implementation + cost budget + emit Ed25519 signed receipt**:
   ```bash
   mc mc verify --file src/auth.ts --mc src/auth.mc --json
   ```
   *(Exits with non-zero code `2` on `REFUTED`, `SPEC_WEAKENING_BLOCKED`, tampered receipts, `HOLE`, or cost budget violations — ready for CI/CD merge gates.)*

### All Subcommands
| Command | Purpose |
|---|---|
| `mc mc route --file <path>` | Classify file into Tier 0 / Tier 1 / Tier 2 |
| `mc mc extract --file <path>` | Generate deterministic `MC1` skeleton contract |
| `mc mc verify --file <path> --mc <path.mc>` | Run tiered verification, Pareto cost check & Ed25519 receipt |
| `mc mc patch --mc <path.mc> --op <op> --node <id>` | Apply atomic delta patch (blocks `SPEC_WEAKENING_BLOCKED`) |
| `mc mc project --mc <path.mc>` | Render human-readable Intent Diff |
| `mc mc fuzz --file <path> --mc <path.mc>` | Run property fuzzer & boundary oracle synthesis |
| `mc mc receipt --verify <receipt.json>` | Verify Ed25519 signature & TOCTOU hashes |
| `mc mc handoff --mc <path.mc>` | Export compact multi-agent handoff card |
| `mc mc adapters` | List all 3-layer universal language adapters |
| `mc mc cache` | Inspect content-addressed proof cache |

---

## Canonical `MC1` Wire Example

```text
MC1|src/auth.ts|policy=strict
N|n1|verify_token|PH|bool|pre:token.len>0|post:res==true=>valid_sig|eff:pure|hole:-|cost:O(n),120us,64kb,0,0,0,2|deps:-
N|n2|charge_card|PP|Result|pre:amount_cents>0,idempotency_key.len>=16|post:charged<=amount_cents|eff:net,io|hole:-|cost:O(1),5000us,256kb,2,1,1,3|deps:n1
```

---

## Built for Colette IDE & Open Ecosystem
- **Colette IDE & Full Docs:** [https://ide.colettes.app](https://ide.colettes.app) · [https://ide.colettes.app/docs/](https://ide.colettes.app/docs/)
- **Author:** Ozegbe Mike Isioma
