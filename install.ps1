$ErrorActionPreference = 'Stop'

$siteOrigin = 'https://ide.colettes.app'
$mcZipUrl = "$siteOrigin/bin/mc-windows-x86_64.zip"
$manifestUrl = 'https://colette-updates.alexleoreeves.workers.dev/distribution.json'
$downloadRoot = 'https://colette-updates.alexleoreeves.workers.dev'

$coletteHome = Join-Path $HOME '.colette'
$docDir = Join-Path $coletteHome 'docs'
$binDir = Join-Path $env:LOCALAPPDATA 'Colette\bin'
New-Item -ItemType Directory -Path $docDir -Force | Out-Null
New-Item -ItemType Directory -Path $binDir -Force | Out-Null

# 1. Write the embedded .mc Sidecar Verification Bridge specification
$mcDoc = @'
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
   - Fast-fail pipeline: Schema/Effect/Leak check -> Independent Property Fuzzing & Boundary Oracle Synthesis (with shrunk counterexamples) -> Formal Symbolic/Interval Discharge -> Bounded Model Checking (`BOUNDED_OK`).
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
'@

$docPath = Join-Path $docDir 'mc-verification-bridge.md'
Set-Content -Path $docPath -Value $mcDoc -Encoding UTF8
Write-Host "Installed .mc documentation -> $docPath"

# 2. Download and install Windows .mc language binary
$work = Join-Path $env:TEMP ('colette-mc-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $work | Out-Null
try {
  $zipPath = Join-Path $work 'mc-windows-x86_64.zip'
  Write-Host "Downloading .mc language runtime from $mcZipUrl..."
  Invoke-WebRequest -Uri $mcZipUrl -OutFile $zipPath -TimeoutSec 120
  Expand-Archive -Path $zipPath -DestinationPath $binDir -Force
  Write-Host "Installed .mc language binaries -> $binDir\mc.exe and $binDir\colette.exe"

  $userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
  if ($userPath -notlike "*$binDir*") {
    [Environment]::SetEnvironmentVariable('Path', "$userPath;$binDir", 'User')
    $env:Path = "$env:Path;$binDir"
    Write-Host "Added $binDir to User PATH."
  }

  # 3. Optionally install Colette IDE desktop MSI when published
  if ($env:COLETTE_MC_ONLY -ne '1') {
    try {
      $manifest = Invoke-RestMethod -Uri $manifestUrl -Method Get -TimeoutSec 15
      if ($manifest.product -eq 'Colette IDE') {
        $item = @($manifest.platforms.windows.downloads | Where-Object { $_.filename -like '*.msi' } | Select-Object -First 1)
        if ($item.Count -gt 0 -and $item[0].filename -match '^[A-Za-z0-9._-]+$' -and $item[0].sha256 -match '^[A-Fa-f0-9]{64}$') {
          $uri = [Uri]::new([Uri]$downloadRoot, [string]$item[0].url)
          if ($uri.Scheme -eq 'https' -and $uri.Host -eq 'colette-updates.alexleoreeves.workers.dev' -and $uri.AbsolutePath.StartsWith('/download/releases/')) {
            $installer = Join-Path $work $item[0].filename
            Invoke-WebRequest -Uri $uri -OutFile $installer -TimeoutSec 600
            $actualHash = (Get-FileHash -Algorithm SHA256 -LiteralPath $installer).Hash
            if ($actualHash -eq $item[0].sha256) {
              $process = Start-Process -FilePath 'msiexec.exe' -ArgumentList @('/i', ('"' + $installer + '"')) -Wait -PassThru
              if ($process.ExitCode -ne 0) { throw "Colette installer returned exit code $($process.ExitCode)." }
            }
          }
        }
      }
    } catch {
      # Desktop MSI release is optional when installing .mc CLI
    }
  }
} finally {
  Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue
}

Write-Host "Done. Run `"$binDir\mc.exe mc adapters`" to verify the .mc verification bridge."
