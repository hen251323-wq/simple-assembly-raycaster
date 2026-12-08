bits 64
default rel

extern printf

extern InitWindow
extern ToggleFullscreen
extern SetTargetFPS
extern WindowShouldClose
extern ClearBackground
extern BeginDrawing
extern EndDrawing
extern CloseWindow
extern IsKeyDown
extern DrawLine
extern GetFrameTime



%define TRUE 1
%define FALSE 0

%define KEY_QUIT 256
%define KEY_FORWARD 87
%define KEY_LEFT 65
%define KEY_BACK 83
%define KEY_RIGHT 68
%define KEY_TURN_LEFT 81
%define KEY_TURN_RIGHT 69



%macro ALIGN_STACK 0
        push rbp
        mov rbp, rsp
        and rsp, -32
%endmacro

%macro RESTORE_STACK 0
        mov rsp, rbp
        pop rbp
%endmacro

%macro COMPARE_KEY_PRESSED 1
        mov rdi, %1
        CALL_C IsKeyDown
        cmp al, TRUE
%endmacro

%macro ABS_INVERSE_FLOAT 1
        fld %1
        fld dword [ONE_FLOAT]
        fxch st1
        fdivp st1, st0
        fabs
%endmacro

%macro PUSH_FLOAT 1
        movss dword [fbuffer], %1
        push qword [fbuffer]
%endmacro

%macro POP_FLOAT 1
        pop qword [fbuffer]
        movss %1, dword [fbuffer]
%endmacro

%macro PUSH_FPU 1
        movss dword [fbuffer], %1
        fld dword [fbuffer]
%endmacro

%macro POP_FPU 1
        fstp dword [fbuffer]
        movss %1, dword [fbuffer]
%endmacro

%macro STORE_FPU 1
        fst dword [fbuffer]
        movss %1, dword [fbuffer]
%endmacro

%macro CALL_C 1
        push rbp
        mov rbp, rsp
        and rsp, -32

        call %1

        mov rsp, rbp
        pop rbp
%endmacro

%macro PRINT_FLOAT 1
        push r10
        push r9
        push r8
        push rcx
        push rdx
        push rsi
        push rdi
        push rax
        PUSH_FLOAT xmm0

        mov rdi, PRINT_FORMAT_FLOAT
        movss dword [fbuffer], %1
        cvtss2sd xmm0, dword [fbuffer]
        mov rax, 1

        CALL_C printf

        POP_FLOAT xmm0
        pop rax
        pop rdi
        pop rsi
        pop rdx
        pop rcx
        pop r8
        pop r9
        pop r10
%endmacro

%macro PRINT_INT 1
        mov rsi, %1
        mov rdi, PRINT_FORMAT_INT
        mov rax, 1

        CALL_C printf
%endmacro



section .rodata
ONE_FLOAT:
        dd 1.0
PRINT_FORMAT_FLOAT:
        db "%f", 10, 0
PRINT_FORMAT_INT:
        db "%d", 10, 0
WINDOW_WIDTH: 
        dd 1920
WINDOW_HEIGHT: 
        dd 1080
WINDOW_TITLE: 
        db "Raycaster", 0
GAME_LEVEL_SIZE: 
        dd 7, 7
GAME_LEVEL: 
        db 1, 1, 1, 1, 1, 1, 1
        db 1, 0, 0, 0, 0, 0, 1  
        db 1, 0, 1, 1, 1, 0, 1  
        db 1, 0, 1, 0, 1, 0, 1 
        db 1, 0, 1, 0, 1, 0, 1
        db 1, 0, 0, 0, 0, 0, 1
        db 1, 1, 1, 1, 1, 1, 1
VIEW_DISTANCE:
        dd 6.0

COLOR_BACKGROUND:
        dd 0xff23110f
COLOR_WALL:
        dd 0x0026331f
COLOR_FLOOR:
        dd 0xff36432f


section .data
fbuffer:
        dq 0.0
ibuffer:
        dd 0

gameShouldQuit:
        db 0

playerPosX: 
        dd 3.5
playerPosY: 
        dd 3.5
playerForwardX: 
        dd 0.0
playerForwardY: 
        dd 1.0
playerRightX: 
        dd -1.0
playerRightY: 
        dd 0.0
playerFov:
        dd 0.66

playerPlaneX: 
        dd 0.0
playerPlaneY: 
        dd 0.0

playerSpeed:
        dd 1.5
playerRotationSpeed:
        dd 1.57



section .text

; float x
; float y
; -> float normalizedX, float normalizedY
normalizeVector:
        PUSH_FPU xmm0
        fmul st0, st0
        PUSH_FPU xmm1
        fmul st0, st0
        faddp st1, st0
        fsqrt
        POP_FPU xmm2

        divss xmm0, xmm2
        divss xmm1, xmm2

        ret

; const float rotation
; float x
; float y
; -> float rotatedX
; -> float rotatedY
rotateVector:
        PUSH_FPU xmm0
        fchs
        fsin
        POP_FPU xmm4
        
        PUSH_FPU xmm0
        fcos
        POP_FPU xmm3

        mulss xmm3, xmm1
        mulss xmm4, xmm2

        subss xmm3, xmm4
        PUSH_FLOAT xmm3

        PUSH_FPU xmm0
        fchs
        fsin
        POP_FPU xmm4

        PUSH_FPU xmm0
        fchs
        fcos
        POP_FPU xmm3

        mulss xmm3, xmm2
        mulss xmm4, xmm1

        addss xmm3, xmm4

        movss xmm1, xmm3
        POP_FLOAT xmm0
        ret

; const dword levelX
; const dword levelY
; -> word levelBlock
getLevelBlock:
        mov eax, esi
        mov rdx, 0
        mul dword [GAME_LEVEL_SIZE]
        lea r11, GAME_LEVEL
        add eax, edi
        add rax, r11
        mov dl, byte [rax]
        ret

; const float rotation
; -> void
playerTurn:
        PUSH_FPU xmm0
        CALL_C GetFrameTime
        PUSH_FPU xmm0
        fmulp st1, st0

        STORE_FPU xmm0
        movss xmm1, dword [playerForwardX]
        movss xmm2, dword [playerForwardY]
        call rotateVector

        movss dword [playerForwardX], xmm0
        movss dword [playerForwardY], xmm1

        POP_FPU xmm0
        movss xmm1, dword [playerRightX]
        movss xmm2, dword [playerRightY]
        call rotateVector

        movss dword [playerRightX], xmm0
        movss dword [playerRightY], xmm1

        ret

; const float directionX
; const float directionY
; -> void
playerMove:
        PUSH_FLOAT xmm0
        PUSH_FLOAT xmm1

        call normalizeVector

        PUSH_FLOAT xmm0
        CALL_C GetFrameTime 
        mulss xmm0, dword [playerSpeed]
        movss xmm2, xmm0
        POP_FLOAT xmm0

        mulss xmm0, xmm2
        mulss xmm1, xmm2
        addss xmm0, dword [playerPosX]
        addss xmm1, dword [playerPosY]

        cvttss2si rdi, xmm0
        cvttss2si rsi, dword [playerPosY]
        call getLevelBlock

        cmp dl, 0
        jne .if_is_free_block_x_end

        .if_is_free_block_x:
                movss dword [playerPosX], xmm0
        .if_is_free_block_x_end:

        cvttss2si rdi, dword [playerPosX]
        cvttss2si rsi, xmm1
        call getLevelBlock

        cmp dl, 0
        jne .if_is_free_block_y_end

        .if_is_free_block_y:
                movss dword [playerPosY], xmm1
        .if_is_free_block_y_end:

        POP_FLOAT xmm0
        POP_FLOAT xmm1
        ret

input:
        COMPARE_KEY_PRESSED KEY_QUIT
        jne .if_quit_end

        .if_quit:
                mov byte [gameShouldQuit], TRUE
                ret
        .if_quit_end:

        COMPARE_KEY_PRESSED KEY_FORWARD
        jne .if_move_forward_end

        .if_move_forward:
                movss xmm0, dword [playerForwardX]
                movss xmm1, dword [playerForwardY]
                call playerMove
        .if_move_forward_end:

        COMPARE_KEY_PRESSED KEY_LEFT
        jne .if_move_left_end

        .if_move_left:
                xorps xmm0, xmm0
                subss xmm0, dword [playerRightX]
                xorps xmm1, xmm1
                subss xmm1, dword [playerRightY]
                call playerMove
        .if_move_left_end:

        COMPARE_KEY_PRESSED KEY_BACK
        jne .if_move_back_end

        .if_move_back:
                xorps xmm0, xmm0
                subss xmm0, dword [playerForwardX]
                xorps xmm1, xmm1
                subss xmm1, dword [playerForwardY]
                call playerMove
        .if_move_back_end:

        COMPARE_KEY_PRESSED KEY_RIGHT
        jne .if_move_right_end

        .if_move_right:
                movss xmm0, dword [playerRightX]
                movss xmm1, dword [playerRightY]
                call playerMove
        .if_move_right_end:

        COMPARE_KEY_PRESSED KEY_TURN_LEFT
        jne .if_turn_left_end

        .if_turn_left:
                movss xmm0, dword [playerRotationSpeed]
                call playerTurn
        .if_turn_left_end:

        COMPARE_KEY_PRESSED KEY_TURN_RIGHT
        jne .if_turn_right_end

        .if_turn_right:
                xorps xmm0, xmm0
                subss xmm0, dword [playerRotationSpeed]

                call playerTurn
        .if_turn_right_end:

        ret

; float position
; float delta
; float direction
; const dword levelPosition
; -> float normalPosition
; -> dword step
getNormalPosition:

        PUSH_FPU xmm2
        fldz
        fcomip st0, st1
        fstp st0
        cvtsi2ss xmm2, rdi
        jb .if_direction_positive
        
        .if_direction_negative:
                subss xmm0, xmm2
                mulss xmm0, xmm1

                mov eax, -1
                jmp .if_end

        .if_direction_positive:
                PUSH_FPU xmm2
                fld1
                faddp st1, st0
                POP_FPU xmm2
                subss xmm2, xmm0
                mulss xmm2, xmm1
                movss xmm0, xmm2
                
                mov eax, 1

        .if_end:
        
        ret

; float directionX
; float directionY
; float cameraX
; float _
; float _
; -> float hitDistance, float normalX, float normalY
raycast:

        ; Ray delta
        fld1
        PUSH_FPU xmm0
        fdivp st1, st0
        fabs
        POP_FPU xmm3

        fld1
        PUSH_FPU xmm1
        fdivp st1, st0
        fabs
        POP_FPU xmm4

        ; Normal y
        PUSH_FLOAT xmm2
        movss xmm2, xmm1

        PUSH_FLOAT xmm1
        PUSH_FLOAT xmm0

        movss xmm0, dword [playerPosY]
        movss xmm1, xmm4

        cvttss2si edi, dword [playerPosY]
        call getNormalPosition
        mov esi, edi
        mov r10d, eax

        PUSH_FPU xmm0
        POP_FLOAT xmm0

        ; Normal x
        movss xmm2, xmm0

        PUSH_FLOAT xmm0

        movss xmm0, dword [playerPosX]
        movss xmm1, xmm3

        cvttss2si edi, dword [playerPosX]
        call getNormalPosition
        mov r9d, eax
        
        PUSH_FPU xmm0

        POP_FLOAT xmm0
        POP_FPU xmm0
        POP_FPU xmm1

        push cx
        xorps xmm2, xmm2
        mov cx, 0
        .loop_raycast:
                comiss xmm0, xmm1
                jb .if_move_normal_x

                .if_move_normal_y:
                        addss xmm1, xmm4
                        add esi, r10d

                        mov cx, 1
                        jmp .if_move_normal_end

                .if_move_normal_x:
                        addss xmm0, xmm3
                        add edi, r9d

                        mov cx, 0

                .if_move_normal_end:

                addss xmm2, dword [ONE_FLOAT]
                comiss xmm2, dword [VIEW_DISTANCE]
                ja .failure

                call getLevelBlock
                cmp dl, 0
                je .loop_raycast
        .loop_raycast_end:

        cmp cx, 0
        jne .if_normal_vertical

        .if_normal_horizontal:
                subss xmm0, xmm3

                cvtsi2ss xmm1, r9d
                xorps xmm2, xmm2
                jmp .if_normal_end

        .if_normal_vertical:
                subss xmm1, xmm4
                movss xmm0, xmm1

                xorps xmm1, xmm1
                cvtsi2ss xmm2, r10d

        .if_normal_end:
        
        pop cx
        POP_FLOAT xmm3
        POP_FLOAT xmm3

        ret

        .failure:
                mov r9d, -1
                cvtsi2ss xmm0, r9d

                pop cx
                POP_FLOAT xmm1
                POP_FLOAT xmm2
                ret

; const float distance
; float normalX
; float normalY
; float viewX
; float viewY
; float _
; -> dword color
light:
        ; Light distance
        movss xmm5, xmm0
        divss xmm5, dword [VIEW_DISTANCE]
        fld1
        PUSH_FPU xmm5
        fsubp st1, st0
        POP_FPU xmm5

        ; Dot normal and view
        mulss xmm1, xmm3
        mulss xmm2, xmm4
        addss xmm1, xmm2
        mulss xmm5, xmm1
        PUSH_FPU xmm5
        fld1
        fcomip st0, st1
        fstp st0
        jae .clamp_brightness_end

        .clamp_brightness:
                fld1
                POP_FPU xmm5
        .clamp_brightness_end:

        mov eax, 0xFF
        cvtsi2ss xmm2, eax
        mulss xmm2, xmm5
        cvttss2si eax, xmm2
        shl eax, 24
        or eax, dword [COLOR_WALL]
        
        ret

; const dword lineHeight
; const dword wallColor
; const dword floorColor
; const word windowX
; -> void
drawWallLine:
        push rdx
        push rsi

        mov rax, 0
        mov rsi, 0

        ; Height / 2
        mov eax, dword [WINDOW_HEIGHT]
        mov ebx, 2
        mov edx, 0
        div ebx
        mov r8d, eax

        ; End y
        mov eax, edi
        mov edx, 0
        div ebx
        add eax, r8d
        push rax

        ; Start y
        mov eax, edi
        mov ebx, -2
        mov edx, 0
        idiv ebx
        add eax, r8d
        push rax

        ; Put x
        mov rdi, 0
        mov di, cx

        mov rdx, 0
        mov dx, cx

        ; Put y
        pop rsi
        pop rcx

        ; Draw Wall
        pop r8

        push rdi
        push rsi
        push rcx
        push rdx
        CALL_C DrawLine

        ; Draw Floor
        pop rdx
        pop rsi
        pop rcx
        pop rdi

        mov ecx, dword [WINDOW_HEIGHT]

        pop r8
        CALL_C DrawLine

        ret

renderLevel:
        mov rax, 0
        mov rcx, 0

        .for_each_window_x:
                push cx

                ; Camera x
                cvtsi2ss xmm0, rcx
                PUSH_FPU xmm0
                mov dword [ibuffer], 2
                fimul dword [ibuffer]
                fidiv dword [WINDOW_WIDTH]
                fld1
                fsubp st1, st0
                POP_FPU xmm2

                ; Ray direction
                movss xmm0, dword [playerRightX]
                mulss xmm0, dword [playerFov]
                movss dword [playerPlaneX], xmm0

                movss xmm0, dword [playerRightY]
                mulss xmm0, dword [playerFov]
                movss dword [playerPlaneY], xmm0

                movss xmm0, xmm2
                mulss xmm0, dword [playerPlaneX]
                addss xmm0, dword [playerForwardX]

                movss xmm1, xmm2
                mulss xmm1, dword [playerPlaneY]
                addss xmm1, dword [playerForwardY]

                PUSH_FLOAT xmm0
                PUSH_FLOAT xmm1

                call raycast

                PUSH_FPU xmm0
                fldz
                fcomip st0, st1
                fstp st0
                ja .for_each_window_x_continue

                POP_FLOAT xmm4
                POP_FLOAT xmm3
                call light

                cvtsi2ss xmm1, dword [WINDOW_HEIGHT]
                divss xmm1, xmm0
                cvttss2si rdi, xmm1

                mov esi, eax
                mov edx, dword [COLOR_FLOOR]
                call drawWallLine

                .for_each_window_x_continue:

                pop cx
                inc cx
                cmp cx, word [WINDOW_WIDTH]
                jne .for_each_window_x
       
        ret

global main
main:
        finit
        push rbp
        mov rax, 0

        mov edi, dword [WINDOW_WIDTH]
        mov esi, dword [WINDOW_HEIGHT]
        lea rdx, WINDOW_TITLE
        CALL_C InitWindow

        CALL_C ToggleFullscreen

        .loop_render:
                
                CALL_C WindowShouldClose
                or dl, byte [gameShouldQuit]
                cmp rax, TRUE
                je .terminate

                call input

                CALL_C BeginDrawing

                mov edi, dword [COLOR_BACKGROUND]
                CALL_C ClearBackground
                
                call renderLevel

                CALL_C EndDrawing
                jmp .loop_render

        .terminate:
        CALL_C CloseWindow

        .finish:
        pop rbp
        mov rax, 0
        ret

        .failure:
        pop rbp
        mov rax, -1
        ret
