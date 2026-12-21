# Writes the safetensors and manifest test fixtures into tests/fixtures/.
# The encoder here is deliberately independent of tigr_modelio: header text is
# written by hand, floats come from .NET BitConverter (little-endian on x64),
# and the manifest digest comes from Get-FileHash.
#   powershell -NoProfile -ExecutionPolicy Bypass -File tests\make_fixtures.ps1
$ErrorActionPreference = 'Stop'
$dir = Join-Path $PSScriptRoot 'fixtures'
New-Item -ItemType Directory -Force $dir | Out-Null

function New-Safetensors([string]$path, [string]$header, [byte[]]$buffer) {
    # Pad the header with spaces so 8+N is a multiple of 8, as the reference writer does.
    $hb = [Text.Encoding]::UTF8.GetBytes($header)
    $pad = (8 - (($hb.Length) % 8)) % 8
    $hb = $hb + ([byte[]](,32 * $pad))
    $len = [BitConverter]::GetBytes([UInt64]$hb.Length)
    $all = New-Object System.Collections.Generic.List[byte]
    $all.AddRange([byte[]]$len); $all.AddRange([byte[]]$hb); $all.AddRange($buffer)
    [IO.File]::WriteAllBytes($path, $all.ToArray())
}

function F64Bytes([double[]]$v) { $o = @(); foreach ($x in $v) { $o += [BitConverter]::GetBytes([double]$x) }; return [byte[]]$o }
function F32Bytes([single[]]$v) { $o = @(); foreach ($x in $v) { $o += [BitConverter]::GetBytes([single]$x) }; return [byte[]]$o }

# Fixture objects contain only ASCII strings, arrays, objects and integers.
function Format-CanonicalFixture($value) {
    if ($value -is [pscustomobject]) {
        [string[]]$keys = @($value.PSObject.Properties.Name)
        [Array]::Sort($keys, [StringComparer]::Ordinal)
        $fields = foreach ($key in $keys) {
            (ConvertTo-Json -InputObject $key -Compress) + ':' + (Format-CanonicalFixture $value.$key)
        }
        return '{' + ($fields -join ',') + '}'
    }
    if ($value -is [array]) {
        $items = foreach ($item in $value) { Format-CanonicalFixture $item }
        return '[' + ($items -join ',') + ']'
    }
    return ConvertTo-Json -InputObject $value -Compress
}

# good.safetensors: f64 "bias" [2], f32 "weight" [2,3], f32 rank-0 "scalar".
$buf = (F64Bytes @(0.1, -7.75)) + (F32Bytes @(1.0, -2.5, 0.25, 3.0, 100.0, -0.125)) + (F32Bytes @(42.0))
$hdr = '{"__metadata__":{"format":"pt","note":"tigr_modelio fixture"},' +
       '"bias":{"dtype":"F64","shape":[2],"data_offsets":[0,16]},' +
       '"weight":{"dtype":"F32","shape":[2,3],"data_offsets":[16,40]},' +
       '"scalar":{"dtype":"F32","shape":[],"data_offsets":[40,44]}}'
New-Safetensors (Join-Path $dir 'good.safetensors') $hdr $buf

# f16.safetensors: an F16 tensor (1.0, 2.0 = 0x3C00, 0x4000) next to an f32 one.
$buf16 = [byte[]](0x00, 0x3C, 0x00, 0x40) + (F32Bytes @(5.0))
$hdr16 = '{"h":{"dtype":"F16","shape":[2],"data_offsets":[0,4]},"w":{"dtype":"F32","shape":[1],"data_offsets":[4,8]}}'
New-Safetensors (Join-Path $dir 'f16.safetensors') $hdr16 $buf16

$zero = '0' * 64
foreach ($name in 'good', 'f16') {
    $p = Join-Path $dir "$name.safetensors"
    $digest = (Get-FileHash $p -Algorithm SHA256).Hash.ToLower()
    $len = (Get-Item $p).Length
    $dtypes = if ($name -eq 'good') { '["f32","f64"]' } else { '["f16","f32"]' }
    $tok = 'a' * 64; $cfg = 'b' * 64
    $json = @"
{
  "schema": "tann.model.manifest/1",
  "manifest_digest": "$zero",
  "model_id": "fixture.$name",
  "version": "0.1.0",
  "family": "fixture",
  "architecture": "decoder_causal_v1",
  "artifact_key": {"model_id": "fixture.$name", "version": "0.1.0", "weights_digest": "$digest",
                   "format": "safetensors", "tokenizer_digest": "$tok", "config_digest": "$cfg"},
  "format": "safetensors",
  "files": [
    {"role": "weights", "digest": "$digest", "byte_len": $len, "media_type": "application/x-safetensors",
     "storage_dtypes": $dtypes},
    {"role": "tokenizer", "digest": "$tok", "byte_len": 10, "media_type": "application/json", "storage_dtypes": []}
  ],
  "tokenizer": {"digest": "$tok", "kind": "bpe", "version": "1"},
  "config_digest": "$cfg",
  "dims": {"layers": 1, "hidden": 3, "heads": 1, "kv_heads": 1, "head_dim": 3, "vocab": 2, "max_context": 8},
  "tensor_limits": {"max_tensors": 16, "max_tensor_bytes": 1024, "max_rank": 8},
  "compute_dtype": "f32",
  "quantization": {"scheme": "none"},
  "required_ops": ["matmul"],
  "inference_support": "UNSUPPORTED",
  "training_support": "UNSUPPORTED",
  "lineage": {"parent_keys": [], "teacher_keys": [], "derivation": "original"},
  "license_ref": "license.mit",
  "source_provenance_ref": "prov.fixture",
  "approval_status": "imported",
  "resource_estimates": [],
  "tested_runtimes": [],
  "origin_id": "origin.local",
  "mutability": "immutable",
  "x_unknown_open_field": {"url": "https://example.invalid/never-fetched", "command": "never-run"}
}
"@
    $obj = ConvertFrom-Json -InputObject $json
    $obj.PSObject.Properties.Remove('manifest_digest')
    $sha = [Security.Cryptography.SHA256]::Create()
    try {
        $canonical = [Text.Encoding]::UTF8.GetBytes((Format-CanonicalFixture $obj))
        $manifestDigest = [BitConverter]::ToString($sha.ComputeHash($canonical)).Replace('-', '').ToLowerInvariant()
    } finally {
        $sha.Dispose()
    }
    $json = $json.Replace($zero, $manifestDigest)
    [IO.File]::WriteAllText((Join-Path $dir "manifest_$name.json"), $json, (New-Object Text.UTF8Encoding($false)))
    "$name.safetensors  bytes=$len  sha256=$digest"
}
