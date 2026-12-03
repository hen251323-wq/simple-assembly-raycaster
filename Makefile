ASM = nasm
ASMFLAGS = -felf64

CC = clang
CFLAGS = -m64 -no-pie -Wall

LIBRARIES = -lraylib -lm
INCLUDES = -I/usr/include/raylib.h

DIRECTORIES = ./bin ./obj
BINARY_FILE = ./bin/raycaster
OBJECT_FILE = ./obj/raycaster.o
SOURCE_FILE = ./raycaster.asm

default: clean all run

all:
	mkdir $(DIRECTORIES)
	$(ASM) $(ASMFLAGS) $(SOURCE_FILE) -o $(OBJECT_FILE) 
	$(CC) $(OBJECT_FILE) $(CFLAGS) $(LIBRARIES) $(INCLUDES) -o $(BINARY_FILE) 

run:
	$(BINARY_FILE)

clean:
	rm -rf $(DIRECTORIES)
