obj-m += speedtest.o
MAKEFLAGS=-w
MDIR:=/lib/modules/$(shell uname -r)/build
#MDIR:=/lib/modules/4.20.12-arch1-1-ARCH/build/

all:
	make -j$(shell getconf  _NPROCESSORS_CONF) -k -C "$(MDIR)" "M=$(CURDIR)" modules

clean:
	make -j$(shell getconf  _NPROCESSORS_CONF) -C "$(MDIR)" "M=$(CURDIR)" clean
	rm -f compile_commands.json

cmake:
	./fix-cmake.sh
