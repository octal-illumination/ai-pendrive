# Signing Material

> **Note:** All documentation and code in this project are purely AI-generated.

Public verification material lives here and is safe to commit. Private keys live
only in the gitignored `secrets/` directory and are backed up directly to the already-encrypted
`gdrive-crypt:ai-pendrive/credentials/` remote (no extra encryption layer).

- `boot-signing-cert.pem` — Secure Boot MOK code-signing certificate (PEM).
- `boot-signing-cert.der` — same certificate encoded for MOK enrollment.
- `release-signing.pub` — OpenSSL Ed25519 public key for release checksums.
- `signing-manifest.json` — fingerprints and key metadata.

Generate keys locally with `scripts/keys/generate-keys.sh`. Signing commands are
local-only; GitHub-hosted workflows never receive private keys. Verify releases
with `scripts/verify-release.sh` before writing media.
