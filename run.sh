rm -rf build/*
sudo make
qemu-system-i386 -fda build/main.img