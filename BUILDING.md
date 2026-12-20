# Build do Kernel (Exynos 9820/9825)

Kernel Samsung **Exynos 9820/9825** (Linux 4.14.356) para Galaxy S10/S10+/S10e/S10 5G e Note10/Note10+.

## Aparelhos suportados

| Código | Aparelho | SoC |
|---|---|---|
| `beyond0lte` | Galaxy S10e | Exynos 9820 |
| `beyond1lte` | Galaxy S10 | Exynos 9820 |
| `beyond2lte` | Galaxy S10+ | Exynos 9820 |
| `beyondx` | Galaxy S10 5G | Exynos 9820 |
| `d1` | Galaxy Note10 | Exynos 9825 |
| `d1xks` | Galaxy Note10 5G (Coreia) | Exynos 9825 |
| `d2s` | Galaxy Note10+ | Exynos 9825 |
| `d2x` | Galaxy Note10+ 5G | Exynos 9825 |
| `d2xks` | Galaxy Note10+ 5G (Coreia) | Exynos 9825 |

## Build pelo GitHub Actions (recomendado)

1. No GitHub, vá em **Actions → Build Kernel (Exynos 9820/9825) → Run workflow**
2. Escolha:
   - **Aparelho**: modelo acima (padrão: `beyond1lte` = Galaxy S10)
   - **Incluir KernelSU**: sim/não
   - **Build para recovery (TWRP)**: sim/não
3. Clique em **Run workflow** e aguarde (~30–60 min na primeira vez; a toolchain Neutron clang-18 é baixada e cacheada)
4. Baixe os artefatos:
   - `kernel-<modelo>-ksu-<n>.zip` — **zip flashável** (boot.img + dtb.img + dtbo.img)
   - `boot-images-<modelo>-<n>` — imagens separadas + `Image` cru

O workflow também roda automaticamente a cada push na `main` (com os valores padrão) e cria uma **Release** quando você publicar uma tag `v*` (ex.: `git tag v1.0 && git push origin v1.0`).

### O que o workflow faz

1. Instala dependências (`bc bison flex libelf-dev libssl-dev cpio zip` etc.)
2. Restaura a toolchain **Neutron clang-18** do cache (ou baixa via `antman`)
3. Clona o **KernelSU** (`tiann/KernelSU`) em `drivers/kernelsu` — o Kconfig fica em `drivers/kernelsu/kernel/Kconfig` e é referenciado incondicionalmente, então a pasta precisa existir até em builds sem KSU
4. Roda `./build.sh --model <modelo> --ksu <y|n> --recovery <y|n>`

## Build local

Requisitos: Linux x86_64, ~20 GB de disco, `git curl bc bison flex libelf-dev libssl-dev libncurses-dev zip cpio`.

```bash
git clone https://github.com/juliermeleal55-stack/M62-backport.git
cd M62-backport
./build.sh --model beyond1lte --ksu y
# ou via wrapper legado:
./build_kernel.sh beyond1lte y n
```

Saída em `build/out/<modelo>/`: `boot.img`, `dtb.img`, `dtbo.img`, `Image` e o zip flashável.

Opções do `build.sh`:

```
-m, --model [valor]     Código do aparelho (obrigatório)
-k, --ksu [y/n]         Incluir KernelSU
-r, --recovery [y/n]    Compilar para Android Recovery (TWRP)
```

## Como funciona o build

```
exynos9820_defconfig + <modelo>.config (+ ksu.config / no-ksu.config / recovery.config)
        │  (merge via regra %.config do kbuild)
        ▼
  make LLVM=1 LLVM_IAS=1 ARCH=arm64 O=out   (Neutron clang-18)
        ▼
  Image → mkbootimg (boot.img + ramdisk) + mkdtimg (dtb.img/dtbo.img) → zip
```

- **KernelSU**: o `build.sh` clona o `tiann/KernelSU` automaticamente se `drivers/kernelsu` não existir.
- **Recovery**: usa `recovery.config` (SELinux permissivo, sem KSU) e gera só o `Image` (sem zip/boot.img).
- **SELinux**: em builds normais fica *enforcing* (correto para uso diário). O permissivo só é ativado no build de recovery.

## Perfil experimental de desempenho (`beyond2lte` / SM-G975F)

O fragmento `arch/arm64/configs/beyond2lte.config` ativa tentativas condicionadas às tabelas do firmware:

- **CPU M4/CPUCL2:** 3,016 GHz só é exposto se a tabela CAL/ACPM contiver exatamente esse OPP.
- **GPU Mali-G76:** o perfil de teste substitui o nível superior por 1 GHz e 937.500 µV, atualiza o LUT/FVMAP e inclui parâmetros PLL correspondentes. Esse valor de tensão e a estabilidade em 1 GHz **não foram validados** neste workspace; não trate como seguro para uso diário.

Esses ajustes ainda não foram compilados nem testados em hardware. **3,32 GHz na CPU não foi implementado**, pois não há neste tree um OPP correspondente validado pelo firmware/ACPM.

## Notas

- O defconfig mantido é o `arch/arm64/configs/exynos9820_defconfig` (4.14.355) + fragmento por modelo. O antigo `exynos9820-m62xx_defconfig` (dump de `.config` da 4.14.187) foi aposentado do fluxo de build por não incluir os drivers específicos de cada aparelho (touchscreen, câmera, áudio etc.).
- Se atualizar a versão da toolchain no `build.sh` (`-S=05012024`), atualize também a chave de cache no `.github/workflows/build.yml`.
- O submódulo `KernelSU-Next` não é usado pelo build (o fluxo usa o `tiann/KernelSU`).
