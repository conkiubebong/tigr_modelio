# Vendored dependencies (not fetched by `daomai install`)

`daomai install` was out of scope for this task, and none of these modules has
a published release this repository could pin. Following `docs/modules.md`'s
manual-installation rule ("place the source under `modules/` and keep its
layout"), their source is copied here **byte for byte, unmodified**, into the
project-local `module/` folder, which DaoMai searches first. Copied 2026-12-21.

| Here | From | Version / revision | Why |
|---|---|---|---|
| `module/sha2/` (`__init__.tg`, `_core256.tg`, `_core512.tg`, `_hasher.tg`) | `E:\github\tigr_sha256\sha2\` | `update.json` latest v0.4.0, git HEAD `f0ab046c70a540b77e29cd75944da205f1681d94` | `sha256` imports `sha2._core256` and `sha2._hasher` (which imports `_core512`) |
| `module/sha256/` (`__init__.tg`, `LICENSE-MIT`, `LICENSE-APACHE`) | `E:\github\tigr_sha256\sha256\` | same | `sha256.sha256_hex(list[int]) -> str`, used by `verify_weights` |
| `module/tensor/` (all files) | `E:\github\tigr_tensor\tensor\` | F01 working tree, unreleased (`versions` empty), no git repository | `TensorDesc`, `BufferDesc`, `TensorError`, dtype registry, `tensor_empty` |

SHA-256 of every vendored file at copy time:

```
0e59f19b3b5fa2a90042ffb2aa7ef65a98fa6e9da87980a10ec973a45ab7ede5  sha2/_core256.tg
bf972b36dcf00641c775c546ae4dcbe95048b7b8c00995fd2f16c2c015c2c4a9  sha2/_core512.tg
c47c7b3900751380edff2cf615c4068736a264ca013266592f2015d0badac657  sha2/_hasher.tg
27a69bb40e24335e6ad2e07111590e90d4f21407227df644408966702664443f  sha2/__init__.tg
313605fbac6945e9324d4825470796b5b7dbc012f523fdc181f6e6fd234eb88f  sha256/LICENSE-APACHE
f9a19511b4e53d126f4c95ff4787011fada65d9284955f7816ae3f48a7cfff99  sha256/LICENSE-MIT
6d08ae8f4746fe2e6ad0bbd642721c550488c950ea05c169b3e15a0b3392b6f0  sha256/__init__.tg
313605fbac6945e9324d4825470796b5b7dbc012f523fdc181f6e6fd234eb88f  tensor/LICENSE-APACHE
f9a19511b4e53d126f4c95ff4787011fada65d9284955f7816ae3f48a7cfff99  tensor/LICENSE-MIT
f8f720e9941bfe334a5e51524726c48dc1a8b63a4e01438b79b29830e35ec0e7  tensor/MODULE_MAP.md
1c04f734356f006ce251c31ab66eb4029ead6e5a681bc19a458764e653590820  tensor/_arena.tg
50557b04967e652c168e1afb37588d3e8515f5155218bfec869e0f9311dbdf72  tensor/_buffer.tg
f45d552c11dad36453beb638aed7f8d6824e4b56758afb9601e4c1476b9ba524  tensor/_dtype.tg
0a238800aa50604b9500f711d3f39d72bac7dd981aa40d3d884b3d18bf69470b  tensor/_errors.tg
bc866c783438441244287fdf3b1ebb98c1fa2ef0a9e99ba30fd14949d6970bce  tensor/_kernels.tg
65fc278e0850818937ea377778880ac1f7b1c2b77ecdd91e7dbfc0338f8b47d7  tensor/_tensor.tg
098f8621c9368a3eba0a965a5ce923552b01ac63eb50d35fad884fe10f23d7c1  tensor/__init__.tg
```

## Not vendored

- **tigr_fs**. `tigr_modelio.native_fileio` uses bounded range reads from the
  native Windows or Linux adapter. The Windows adapter additionally needs
  `tigr_win32`. The base reader uses DaoMai's built-in `fs` module and applies
  its cap after reading. See the [tested local revisions](../README.md#tests).
- **tigr_wire**. `tigr_modelio.verified_manifest` decodes and checks the
  canonical digest using the sibling wire checkout. The base manifest decoder
  does not import that checkout.
- **tigr_json** (v0.4.4). Its value parser keeps the last value of a duplicate
  key (contract: `MALFORMED/json.duplicate_key`) and allows depth 127 (contract:
  32), and it would build a full value tree. `tigr_modelio/_json.tg` is a small
  strict pull reader instead, so no allocation depends on a size the document
  claims.

When these dependencies are released, switch to `daomai install` with pinned
versions and delete this folder. Do not patch the copies in place.
