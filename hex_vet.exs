# hex_vet.exs — Security version ledger for unifi_api
#
# Records the minimum acceptable Hex package versions for direct and
# transitive deps that have shipped security advisories. CI verifies
# that every entry here is present in `mix.lock` at or above the floor
# declared below (see `.github/workflows/ci.yml` `hex_vet` job).
#
# The check is FAIL-BLOCKING as of v0.4.0: a lock entry below its floor,
# or a ledger entry that has vanished from `mix.lock`, halts CI with a
# non-zero exit. A vanished entry is a failure on purpose — it means the
# ledger has gone stale (dep dropped or renamed) and needs a re-vet,
# which must be a deliberate edit here rather than a silent pass.
#
# Format: `{package_name_atom, ">= floor_version"}`. The check passes
# iff `mix.lock` pins the package at a version `>= floor_version`.
# This file is plain Elixir data — no Mix, no functions, no aliases —
# because the CI gate reads it with `Code.eval_file/1` under bare
# `elixir -e`, with no project loaded.
#
# Source: `/phx-deps-audit` triage (`deps-audit.md`) — 11 CVEs across
# mint ×3, hpax ×1, req ×2, plug ×2 (+transitives finch/plug_crypto).
#
# Re-vetted 2026-12-19 after the in-range `mix deps.update --all`, which
# picked up further advisories: mint 1.10–1.12 (CVE-2026-82728, -82729,
# -82672, -91043, -92103, -94194, -144982, -140329, -134902, -143856,
# -144881, -142018), hpax 1.1.1 (CVE-2026-144493, -129527, -139970),
# plug 1.20.4–1.20.5 (CVE-2026-120287, -130409, -135639) and plug_crypto
# 2.2.1 (CVE-2026-105963). Versions and outer (registry) checksums as
# recorded in `mix.lock`:
#
#   req          0.7.5    576853c4bf403faa3c1fa5d093e0759227083b78f8a6864c67d62c0a9c45514d
#   finch        0.25.0   9fd9a2c47a9033f4d70fad6e7d656948c08bc6652699de20e609a5917c0bb0a5
#   mint         1.12.1   8b988da21b966e2fc7dc7b0086909e23c571c499bf6225b5a6729e84e8e7f00c
#   hpax         1.1.1    0eef23a72942a8959cd77f61ba681cf1f0a5c55082414d501a89cda411a86c78
#   plug         1.20.6   180b1424d7e99a797c5d58e9c4b9a617da230ffb9ff39947f7d988e91e9903ce
#   plug_crypto  2.2.1    4417ccbd8f85e627321cd07d2ab9c4b621f1fd883b9905af241f9b4b780b94b6
#
# The floors below are raised to those vetted versions, so a downgrade
# to a version that predates this audit fails the gate.

[
  {:req, ">= 0.7.5"},
  {:mint, ">= 1.12.1"},
  {:hpax, ">= 1.1.1"},
  {:plug, ">= 1.20.6"},
  {:finch, ">= 0.25.0"},
  {:plug_crypto, ">= 2.2.1"}
]
