# tigr_modelio module map

| File | Public symbols |
|---|---|
| `tigr_modelio/__init__.tg` | re-exports below |
| `tigr_modelio/safetensors.tg` | `Limits`, `SafetensorsIndex`, `map_dtype`, `read_header_len`, `parse_header`, `parse`, `check_loadable_dtype`, `load_tensor`, `load_all` |
| `tigr_modelio/manifest.tg` | `SCHEMA`, `ArtifactKey`, `ArtifactFile`, `ModelManifest`, `check_digest`, `check_id`, `check_semver`, `validate_artifact_key`, `validate_manifest`, `parse_manifest_json`, `check_loadable`, `verify_weights` |
| `tigr_modelio/fileio.tg` | `read_file_bounded`, `verify_and_load` |
| `tigr_modelio/_json.tg` | internal strict pull JSON reader (`Cursor`, `read_string`, `read_int`, `skip_value`, ...); `string_to_bytes` |
| `module/` | vendored `sha2`, `sha256`, `tensor` (see `module/VENDORED.md`) |
| `tests/test_modelio.tg` | 125 checks |
| `tests/make_fixtures.ps1` | independent fixture writer (.NET BitConverter + Get-FileHash) |

Dependencies: `tensor` (tigr_tensor, descriptor + allocation), `sha256` (tigr_sha256),
built-in `fs` and `mem`. Must not be imported by `tigr_modelcache`.
