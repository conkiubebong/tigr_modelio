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

```
import fs
from tigr_modelio import parse_manifest_json, verify_and_load

man = parse_manifest_json(fs.read_bytes("model.manifest.json"))
data: list[int] = fs.read_bytes("model.safetensors")
tensors = verify_and_load(man, data, "job.1")   # caller closes each tensor
```

Status: local only, unreleased, `verified_targets: []`. Tested on windows-x64
(`daomai run` and a `--strict` native build); android-arm64/armv7 build only.

## Tests

```
powershell -NoProfile -ExecutionPolicy Bypass -File tests\make_fixtures.ps1   # regenerate fixtures
daomai run tests/test_modelio.tg
daomai build tests/test_modelio.tg --strict -o out\test_modelio.exe --target windows-x64
```

See `module/VENDORED.md` for the vendored `tigr_sha256` and `tigr_tensor`
sources and why `tigr_fs`/`tigr_json` are not used.
