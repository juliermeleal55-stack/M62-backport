#!/bin/bash
# Legacy entry point kept for compatibility.
# The full build (Neutron clang-18 toolchain, KernelSU, boot.img/dtb.img/dtbo.img
# and flashable zip) is handled by build.sh — see BUILDING.md.
#
# Usage: ./build_kernel.sh [model] [ksu:y|n] [recovery:y|n]
#   model: beyond0lte beyond1lte beyond2lte beyondx d1 d1xks d2s d2x d2xks
#          (default: beyond1lte = Galaxy S10)

MODEL="${1:-beyond1lte}"
KSU="${2:-y}"
RECOVERY="${3:-n}"

exec ./build.sh --model "$MODEL" --ksu "$KSU" --recovery "$RECOVERY"
