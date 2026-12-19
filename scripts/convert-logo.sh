#!/usr/bin/env bash
# Converts an SVG logo to a PNG that meets NuGet's package icon requirements:
# PNG or JPEG, at most 1 MB, and square (128x128 recommended).
# See https://learn.microsoft.com/nuget/reference/msbuild-targets#packageicon
#
# Usage: scripts/convert-logo.sh [input.svg] [output.png] [size]
#   input.svg   SVG to convert (default: logo.svg at the repository root)
#   output.png  PNG to write (default: input path with a .png extension)
#   size        Width and height in pixels (default: 128)
#
# Uses the first available of rsvg-convert, inkscape or ImageMagick.

set -euo pipefail

# shellcheck source=lib/scripts-common/all.sh
source "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/lib/scripts-common/all.sh"

readonly MAX_BYTES=$((1024 * 1024))

repo_root="$(path_repo_root)"
input="${1:-${repo_root}/logo.svg}"
output="${2:-${input%.svg}.png}"
size="${3:-128}"

[[ -f "${input}" ]] || console_die "Input SVG not found: ${input}"
[[ "${size}" =~ ^[1-9][0-9]*$ ]] || console_die "Size must be a positive integer: ${size}"

converter="$(cmd_first_of rsvg-convert inkscape magick)" ||
  console_die "No SVG converter found. Install librsvg (rsvg-convert), Inkscape or ImageMagick."
case "${converter}" in
  rsvg-convert)
    rsvg-convert --width "${size}" --height "${size}" --keep-aspect-ratio --format png --output "${output}" "${input}"
    ;;
  inkscape)
    inkscape "${input}" --export-type=png --export-filename="${output}" \
      --export-width="${size}" --export-height="${size}" 2> /dev/null
    ;;
  magick)
    magick -background none -density 384 "${input}" -resize "${size}x${size}" \
      -gravity center -extent "${size}x${size}" "PNG32:${output}"
    ;;
esac

bytes="$(wc -c < "${output}")"
(( bytes <= MAX_BYTES )) || console_die "Converted icon is ${bytes} bytes, over NuGet's 1 MB limit: ${output}"

echo "Wrote ${output} (${size}x${size}, ${bytes} bytes)"
