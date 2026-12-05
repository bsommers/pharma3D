#!/bin/sh
# Bot-played screenshots of every level: tools/shots.sh [outdir] [shot-at seconds] [godot binary]
# Runs under xvfb with the OpenGL renderer (works on a GPU-less box).
OUT="${1:-out/shots}"; AT="${2:-20}"; G="${3:-tools/godot.sh}"
mkdir -p "$OUT"
for L in l01-pharmacy l02-main-store l03-cafe l04-tire-shop l05-specials l06-customer-service l07-rotisserie l08-bakery l09-product-demos l10-christmas-trees l11-breakrooms l12-bathrooms l13-loading-docks; do
  timeout 300 xvfb-run -a "$G" --rendering-driver opengl3 --path . -- --level=$L --seed=1 --bot --fast=4 --shot="$OUT/$L.png" --shot-at="$AT" 2>&1 | grep -E "^shot|SCRIPT ERROR" | head -3
done
