# tigr_modelio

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

Status: local only, unreleased, `verified_targets: []`. On DaoMai 0.2.36,
the base suite passed under the strict interpreter and native Windows/Linux
x64. The verified adapter passed under the interpreter and native Windows/Linux
x64 with default ownership checking. The native file adapter also passed
strict native builds on Windows/Linux x64.

## Tests

```
powershell -NoProfile -ExecutionPolicy Bypass -File tests\make_fixtures.ps1
daomai run --strict --no-cache --path . --path ../tigr_tensor --path module tests/test_modelio.tg
daomai build tests/test_modelio.tg --strict --no-cache --path . --path ../tigr_tensor --path module -o out/test_modelio.exe --target windows-x64
out\test_modelio.exe
daomai run --no-cache --path . --path ../tigr_tensor --path module --path ../tigr_wire tests/test_verified_manifest.tg
daomai build tests/test_native_fileio.tg --strict --path . --path ../tigr_tensor --path module --path ../tigr_fs --path ../tigr_win32 --target windows-x64 -o out/test_native_fileio.exe
out\test_native_fileio.exe
```

For Linux x64, build with `--target linux-x64` and run the output on Linux.
Use `--features modelio-linux` instead of the `tigr_win32` path for the native
file adapter. Build the verified manifest test with the same source paths as
its `daomai run` command. When runtime discovery needs an explicit path, pass
`--path` with the installed DaoMai directory containing `rt/`.

Local gates used `tigr_tensor@01f3e3e`, `tigr_wire@81173fd`,
`tigr_fs@4fe13b9`, and `tigr_win32@90d8acd`. The verified manifest adapter
requires default ownership checking because strict compilation reports
ownership diagnostics in `tigr_wire`. See `module/VENDORED.md` for the interpreter lane's bundled
integrity and tensor sources.
