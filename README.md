# Simple Assembly Raycaster
Cool x86 assembly raycaster of a little garden, made using nasm and raylib. <br>
Based on [this](https://lodev.org/cgtutor/raycasting.html). <br>
Uses a simple lambertian reflectance algorithm for lighting. <br>
Tested only using a linux kernel.

## Requirements

- make
- clang
- nasm
- raylib (*header must be located at '/usr/include/'*)

## Build

Build and run by calling: <br>
`make`

Binaries are built into the *'./bin'* directory.
