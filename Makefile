CC = clang
FLAGS = -O2 -fobjc-arc -Wall -Wextra -Werror -framework Foundation
.PHONY: all test
all: build/BatteryIconFix

build/BatteryIconFix: src/main.m src/Device.m src/Device.h
	@mkdir -p build
	$(CC) $(FLAGS) -framework IOKit src/main.m src/Device.m -o $@

build/tests: tests/Tests.m src/Device.m src/Device.h
	@mkdir -p build
	$(CC) $(FLAGS) -Isrc tests/Tests.m src/Device.m -o $@

test: all build/tests
	./build/tests
	/bin/bash -n install.sh
	/bin/bash -n uninstall.sh
	/bin/bash tests/installer.sh
