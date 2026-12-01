#!/usr/bin/env bash
# Kirim proyek ini ke GitHub dari Termux (otomatis ikut .github/workflows/build.yml)
set -e
cd "$(dirname "$0")"
command -v git >/dev/null || pkg install -y git
read -p "Username GitHub : " U
read -p "Nama repo       : " R
read -s -p "Token GitHub (scope: repo + workflow): " T; echo
git init -q
git config user.name "$U"; git config user.email "$U@users.noreply.github.com"
git checkout -q -B main
git add -A
git commit -qm "Nobax Flutter + workflow build" || true
git remote remove origin 2>/dev/null || true
git remote add origin "https://github.com/$U/$R.git"
git push -u "https://$U:$T@github.com/$U/$R.git" main --force
echo; echo "Selesai. Cek: https://github.com/$U/$R/actions"
