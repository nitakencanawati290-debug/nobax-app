#!/usr/bin/env bash
# Menerapkan file/ikon unggahan sendiri (jika ada) ke proyek Flutter sebelum build.
python3 -m pip install -q pillow >/dev/null 2>&1 || python3 -m pip install -q --break-system-packages pillow >/dev/null 2>&1 || true
python3 tool/custom.py || true
