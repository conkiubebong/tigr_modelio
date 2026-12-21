# tigr_modelio

## Package install

```sh
daomai install tigr_tensor-0.1.0 tigr_sha256-0.4.0 tigr_modelio-0.1.0
```

Use DaoMai 0.2.36 for the verified source and native x64 smoke checks. Set
DAOMAI_GITHUB_AUTH to a GitHub Authorization header for the private packages.

Optional adapters use the explicitly documented sibling source checkouts.

Read-only, bounded model file support for the TANN contract v1
(`TigrAI/contracts/v1/wire.md` section 5):

- **safetensors**: strict, bounded header parser and a loader into `tigr_tensor`
  `TensorDesc`/`BufferDesc` (f32 and f64; f16/bf16 are indexed but refused with
  `UNSUPPORTED/dtype.<x>_unverified`, contract Q5).
- **ModelManifest** (`tann.model.manifest/1`): types, a bounded JSON decoder, the
  validation rules, and the loadability rule.
- **verify_weights**: byte length and SHA-256 against the manifest *before* the
  header is parsed or any tensor is allocated.
- **GGUF: NOT IMPLEMENTED.** `gguf_allowlisted` manifests validate, and loading
  raises `UNSUPPORTED/format.gguf_not_implemented`.

Nothing from a file or a manifest is executed or used as a path, URL or command.

For artifact onboarding, build natively and use these explicit adapters:

```python
from tigr_modelio import verify_and_load
from tigr_modelio.native_fileio import read_file_bounded
from tigr_modelio.verified_manifest import parse_verified_manifest_json

manifest_bytes = read_file_bounded("model.manifest.json", 1048576)
man = parse_verified_manifest_json(manifest_bytes)
weights = read_file_bounded("model.safetensors", 16777216)
tensors = verify_and_load(man, weights, "job.1")
```

The verified adapter checks the canonical digest of the manifest, including
extension fields. Integrity verification assumes the caller trusts the expected
artifact identity. Weights are checked against the resulting manifest before
loading. The native file adapter bounds the read even if the file grows during
the operation.

The base `parse_manifest_json` validates contract fields and the digest's
syntax. The base `read_file_bounded` uses the interpreter-compatible
whole-file read and applies its cap afterward. Keep that reader for already
bounded, trusted local files.

```
import fs
from tigr_modelio import parse_manifest_json, verify_and_load

man = parse_manifest_json(fs.read_bytes("model.manifest.json"))
data: list[int] = fs.read_bytes("model.safetensors")
tensors = verify_and_load(man, data, "job.1")   # caller closes each tensor
```

On DaoMai 0.2.36,
the base suite and verified manifest adapter passed with `--strict` under
the interpreter and native Windows/Linux x64. The native file adapter also
passed strict native builds and execution on both hosts.

## Tests

```powershell
$runtime = Split-Path (Get-Command daomai).Source
$base = @('--strict', '--no-cache', '--path', $runtime, '--path', '.', '--path', '../tigr_tensor', '--path', 'module')
New-Item -ItemType Directory -Path out -Force | Out-Null
daomai run @base tests/test_modelio.tg
daomai run @base --path ../tigr_wire tests/test_verified_manifest.tg
daomai build tests/test_modelio.tg @base --target windows-x64 -o out/test_modelio.exe
daomai build tests/test_verified_manifest.tg @base --path ../tigr_wire --target windows-x64 -o out/test_verified_manifest.exe
daomai build tests/test_native_fileio.tg @base --path ../tigr_fs --path ../tigr_win32 --target windows-x64 -o out/test_native_fileio.exe
./out/test_modelio.exe
./out/test_verified_manifest.exe
./out/test_native_fileio.exe
```

For Linux x64, build with `--target linux-x64`, use output names without the
`.exe` suffix, and run the binaries from the module root on Linux.
Use `--features modelio-linux` instead of the `tigr_win32` path for the native
file adapter. The native tests were run in Debian WSL. The manifest test checks
a canonical fixture, accepts whitespace changes, and rejects tampered fields.

Local gates used `tigr_tensor@01f3e3e64c05183d729beeefa89dfefe73f54f2a`,
`tigr_wire@18f19b27b96e8469e40d7ce2b102004f497b1c10`, `tigr_fs@b8597a89aa29c0b1ddeb7b87bdc5dbd9b631f228`,
and `tigr_win32@90d8acd`. See `module/VENDORED.md` for bundled integrity and
tensor sources.
