# Nobax - Flutter (build otomatis lewat GitHub Actions)

Workflow ada di `.github/workflows/build.yml` (folder tersembunyi `.github`, jangan terlewat saat upload).

## Cara kirim ke GitHub dari Termux
1. Buat repo kosong di github.com (New repository, tanpa README).
2. Buat token: GitHub > Settings > Developer settings > Personal access tokens (classic)
   > centang `repo` dan `workflow`.
3. Di Termux:  `cd ~/ppek_flutter && bash push_github.sh`  (isi username, repo, token)
4. Buka tab **Actions** di repo: harus ada workflow "Build Nobax". Build jalan otomatis
   setiap push ke `main`. Hasil: tab **Releases** (nobax.apk, .aab, dll) dan Artifacts.

## Opsional
- `CONFIG_URL`: Settings > Secrets and variables > Actions > Variables (link raw server.json).
- Rilis bernomor: `git tag v1.0.0 && git push --tags`.
- Android memakai Gradle (flutter build apk/appbundle). Tanda tangan default = debug key
  (bisa dipasang langsung). Untuk Play Store perlu keystore sendiri.

## Workflow
- `build.yml` : Flutter semua platform. Android dibangun 2 versi: `nobax.apk` (notifikasi native)
  dan `nobax-lite.apk` (cadangan tanpa notifikasi native). Rilis dibuat otomatis.
- `apk-native.yml` : html2apk / web2apk / native (Kotlin, Gradle). Dipicu manual (Run workflow)
  atau dari aplikasi: menu "..." > Bangun APK (memakai token owner).
- Token GitHub: classic dengan scope `repo` + `workflow`.

## Build dengan file/ikon/nama sendiri
Dipicu dari aplikasi (Bangun APK). File unggahan disimpan di branch `uploads` (`b/<id>/index.html`,
`b/<id>/icon.png`); workflow mengambilnya lewat input `build_id`. Rilis diberi tag `b-<id>`
sehingga aplikasi bisa menampilkan tombol Download.
