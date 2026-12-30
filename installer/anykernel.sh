### AnyKernel3 - Galaxy S10 Exynos (beyond1lte) - OVERCLOCK
properties() { '
kernel.string=Julier >_< OVERCLOCK (S10, teste)
do.devicecheck=1
do.modules=0
do.systemless=1
do.cleanup=1
do.cleanuponabort=0
device.name1=beyond1lte
device.name2=
supported.versions=
supported.patchlevels=
supported.vendorpatchlevels=
'; }

BLOCK=boot;
IS_SLOT_DEVICE=0;
RAMDISK_COMPRESSION=auto;
PATCH_VBMETA_FLAG=auto;

. tools/ak3-core.sh;

split_boot;
flash_boot;

# device tree fica em extra/ para nao ser embutido no boot.img
cp -f $AKHOME/extra/dtbo.img $AKHOME/extra/dtb.img $AKHOME/;
flash_generic dtbo;
flash_generic dtb;
