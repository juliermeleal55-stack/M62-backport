#!/usr/bin/env bash
# Monta o ZIP instalável (TWRP) do S10 ou S10+ Exynos a partir de um kernel já compilado.
# Uso, na raiz do repositório:  bash installer/montar.sh <beyond1lte|beyond2lte> [pasta_do_build] [arquivo.zip]
set -euo pipefail

MODEL=${1:-}
case "$MODEL" in
  beyond1lte) APARELHO=S10-G973F ;;
  beyond2lte) APARELHO=S10plus-G975F ;;
  *) echo "Informe o modelo: beyond1lte (S10) ou beyond2lte (S10+)." >&2; exit 1 ;;
esac
OUT=${2:-out}
ZIP=$(realpath -m "${3:-$APARELHO-Julier-OC.zip}")
AK3_REV=41f04bdb4ee30a44e429c2c1131d5e8bb32b15f1
IMAGE="$OUT/arch/arm64/boot/Image"

[ -f "$IMAGE" ] || { echo "Kernel não encontrado em $IMAGE. Compile antes." >&2; exit 1; }

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

git init -q "$work/ak"
git -C "$work/ak" fetch -q --depth 1 https://github.com/osm0sis/AnyKernel3 "$AK3_REV"
git -C "$work/ak" checkout -q FETCH_HEAD

mkdir -p "$work/zip/extra"
cp -r "$work/ak/LICENSE" "$work/ak/META-INF" "$work/ak/tools" "$work/zip/"
sed "s/__MODELO__/$MODEL/g" installer/anykernel.sh > "$work/zip/anykernel.sh"
cp "$IMAGE" "$work/zip/Image"

./toolchain/mkdtimg cfg_create "$work/zip/extra/dtb.img" build/dtconfigs/exynos9820.cfg -d "$OUT/arch/arm64/boot/dts/exynos"
./toolchain/mkdtimg cfg_create "$work/zip/extra/dtbo.img" "build/dtconfigs/$MODEL.cfg" -d "$OUT/arch/arm64/boot/dts/samsung"

rm -f "$ZIP"
(cd "$work/zip" && zip -q -r9 "$ZIP" .)
echo "Instalador criado: $ZIP"
