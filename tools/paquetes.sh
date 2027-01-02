#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
dest=build/paquetes
mkdir -p "$dest"
# Build fresh archives to avoid retaining older extras or binaries on re-export.
bundle=$(mktemp -d)
zip -qj "$bundle/Jodaracers-Freestyle-Instalar-Windows-x64.zip" build/Instalar-Jodaracers.exe GODOT-NOTICES.txt JUGAR.txt
zip -qj "$bundle/Jodaracers-Freestyle-Portable-Windows-x64.zip" build/windows/Jodaracers.exe GODOT-NOTICES.txt JUGAR.txt
zip -qj "$bundle/Jodaracers-Freestyle-Linux-x64.zip" build/linux/Jodaracers.x86_64 GODOT-NOTICES.txt JUGAR.txt
for file in "$bundle"/*.zip; do
    unzip -tq "$file"
    mv "$file" "$dest/"
done
rmdir "$bundle"
cd "$dest"
sha256sum Jodaracers-Freestyle-*.zip > SHA256SUMS.txt
