ASM=nasm
SRC_DIR=src
BUILD_DIR=build

# Floppy disk image - fat12
#dd if=/dev/zero of=${BUILD_DIR}/main.img bs=512 count=2880 --> copy zero to main.img, in bs=512-->512byte block size, for count=2880-->2880 times
#mkfs.fat -F 12 -n "chaOS" ${BUILD_DIR}/main.img --> formats main.img into fat12
#dd if=${BUILD_DIR}/bootloader.bin of=${BUILD_DIR}/main.img conv=notrunc -->copy bootloader.bin to main.img, at a block level
#mcopy -i ${BUILD_DIR}/main.img ${BUILD_DIR}/kernel.bin "::kernel.bin" --> copy kernel.bin to main.img, at a file level, :: --> root dir, in MSDOS filesystem
floppy_disk_image: ${BUILD_DIR}/main.img
${BUILD_DIR}/main.img: bootloader kernel
	dd if=/dev/zero of=${BUILD_DIR}/main.img bs=512 count=2880
	mkfs.fat -F 12 -n "CHAOS" ${BUILD_DIR}/main.img
	dd if=${BUILD_DIR}/bootloader.bin of=${BUILD_DIR}/main.img conv=notrunc
	mcopy -i ${BUILD_DIR}/main.img ${BUILD_DIR}/kernel.bin "::kernel.bin"

# Bootloader
bootloader:	${BUILD_DIR}/bootloader.bin
${BUILD_DIR}/bootloader.bin:
	${ASM} ${SRC_DIR}/bootloader/boot.asm -f bin -o ${BUILD_DIR}/bootloader.bin
# Kernel
kernel: ${BUILD_DIR}/kernel.bin
${BUILD_DIR}/kernel.bin:
	${ASM} ${SRC_DIR}/kernel/main.asm -f bin -o ${BUILD_DIR}/kernel.bin
