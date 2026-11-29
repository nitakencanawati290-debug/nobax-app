# Nobax AI - Flutter (build otomatis lewat GitHub Actions)

Workflow ada di `.github/workflows/build.yml` (folder tersembunyi `.github`, jangan terlewat saat upload).

## Cara kirim ke GitHub dari Termux
1. Buat repo kosong di github.com (New repository, tanpa README).
2. Buat token: GitHub > Settings > Developer settings > Personal access tokens (classic)
   > centang `repo` dan `workflow`.
3. Di Termux:  `cd ~/ppek_flutter && bash push_github.sh`  (isi username, repo, token)
4. Buka tab **Actions** di repo: harus ada workflow "Build Nobax AI". Build jalan otomatis
   setiap push ke `main`. Hasil: tab **Releases** (nobax-ai.apk, .aab, dll) dan Artifacts.

## Opsional
- `CONFIG_URL`: Settings > Secrets and variables > Actions > Variables (link raw server.json).
- Rilis bernomor: `git tag v1.0.0 && git push --tags`.
- Android memakai Gradle (flutter build apk/appbundle). Tanda tangan default = debug key
  (bisa dipasang langsung). Untuk Play Store perlu keystore sendiri.
