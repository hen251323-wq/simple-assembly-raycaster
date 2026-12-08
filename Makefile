OS = linux

ASM = nasm
ASMFLAGS =

CC = clang
CFLAGS = -m64 -Wall

LIBRARY_DIR = lib/$(OS)
OS_LIBRARIES = 
LIBRARIES = -L$(LIBRARY_DIR) -lraylib
INCLUDES = -Iinclude

DIRECTORIES = bin obj
BINARY_DIR = bin
BINARY_NAME = raycaster
OS_BINARY_EXT = 
OBJECT_FILE = obj/raycaster.o
SOURCE_FILE = raycaster.asm

ifeq ($(OS), linux)
	ASMFLAGS += -felf64
	OS_LIBRARIES += -lGL -lm -lpthread -ldl -lrt -lX11 
	CFLAGS += -target x86_64-pc-linux
endif

default: clean all run
build: clean all

all:
	mkdir $(DIRECTORIES)
	$(ASM) $(ASMFLAGS) $(SOURCE_FILE) -o $(OBJECT_FILE) 
	$(CC) $(OBJECT_FILE) $(CFLAGS) $(OS_LIBRARIES) $(LIBRARIES) $(INCLUDES) -o $(BINARY_DIR)/$(BINARY_NAME)$(OS_BINARY_EXT)

run:
	$(BINARY_DIR)/$(BINARY_NAME)

clean:
	rm -rf $(DIRECTORIES)
