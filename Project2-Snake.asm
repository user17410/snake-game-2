# CS 21 26.1 - Project 2
# Snake Game in RISC-V with LED Display
#
# Group Members:
# Paul Deo Carpenteros
# Jesse David Francisco

# Add LED Matrix 0 and set its width and height to 8.
# Head = yellow, body = green, food = red, empty = off.

.data

# -----------------------------------------------------------
# handles user input and game state
# each snake segment is stored as row * 8 + column
# snake_positions[0] is the head, the last entry is the tail
# direction: 0 = up, 1 = right, 2 = down, 3 = left
# -----------------------------------------------------------
input: .zero 256
player_score: .byte 0
snake_length: .byte 0
snake_positions:
snake_head_position: .zero 1
snake_body_position: .zero 7
direction: .byte 0
apple_current_position: .byte 0
apple_index: .byte 0

# original deterministic food locations
apple_positions:
    .byte 0
    .byte 3
    .byte 7
    .byte 31
    .byte 63
    .byte 60
    .byte 56
    .byte 32

# -----------------------------------------------------------
# handles console output and prompts
# -----------------------------------------------------------
main_menu: .string "Choose [1] or [2]:\n[1] New Game\n[2] Start from a State\n>> "
start_from_state_line_1: .string "Input Length: "
start_from_state_line_2: .string "Input Snake Coordinates: "
start_from_state_line_3: .string "Input Initial Snake Head Direction: "
start_from_state_line_4: .string "Input Food Location (row, column): "
invalid_input: .string "Invalid input, select [1] or [2] only!\n\n"
invalid_state: .string "Invalid starting state. Please try again.\n"
invalid_move: .string "Invalid move. Enter W, A, S, D, or X.\n"
enter_move: .string "Enter a move: "
print_snake_length: .string "Snake's length: "
print_score: .string "Score: "
exit_game: .string "Exiting game\n"
game_over: .string "Game over\n"
game_win: .string "Congratulations! Your snake has reached length 8!\n"

.text

# -----------------------------------------------------------
# main menu
# -----------------------------------------------------------
main:
    la t0, player_score
    sb zero, 0(t0)

    la a0, main_menu
    li a7, 4
    ecall

    jal get_input

    bnez a2, handle_invalid_input

    li t0, 49
    beq a0, t0, first

    li t0, 50
    beq a0, t0, second

    j handle_invalid_input

# -----------------------------------------------------------
# initializes a new game
# head to tail: (3,3), (3,2), (3,1)
# -----------------------------------------------------------
first:
    la t0, snake_positions
    li t1, 27
    sb t1, 0(t0)
    li t1, 26
    sb t1, 1(t0)
    li t1, 25
    sb t1, 2(t0)

    la t0, snake_length
    li t1, 3
    sb t1, 0(t0)

    la t0, direction
    li t1, 1
    sb t1, 0(t0)

    la t0, apple_index
    li t1, 7
    sb t1, 0(t0)

    jal spawn_apple
    j game

# -----------------------------------------------------------
# initializes the game from a user-defined state
# accepts the original coordinate input format
# -----------------------------------------------------------
second:
    la t0, player_score
    sb zero, 0(t0)

    la t0, apple_index
    sb zero, 0(t0)

    la a0, start_from_state_line_1
    li a7, 4
    ecall

    jal get_input

    bnez a2, handle_invalid_state
    addi t0, a0, -48
    li t1, 3
    blt t0, t1, handle_invalid_state
    li t1, 7
    bgt t0, t1, handle_invalid_state

    la t1, snake_length
    sb t0, 0(t1)

    la a0, start_from_state_line_2
    li a7, 4
    ecall

    jal get_input

    la s0, snake_positions
    la t0, snake_length
    lbu s1, 0(t0)

    parse_loop:
        jal next_digit
        blt a0, zero, handle_invalid_state
        slli s2, a0, 3

        jal next_digit
        blt a0, zero, handle_invalid_state
        add s2, s2, a0

        sb s2, 0(s0)
        addi s0, s0, 1
        addi s1, s1, -1
        bnez s1, parse_loop

    jal next_digit
    li t0, -1
    bne a0, t0, handle_invalid_state

    jal validate_snake
    beqz a0, handle_invalid_state

    la a0, start_from_state_line_3
    li a7, 4
    ecall

    jal get_input
    bnez a2, handle_invalid_state
    andi a0, a0, 223

    li t0, 85
    beq a0, t0, initial_up
    li t0, 82
    beq a0, t0, initial_right
    li t0, 68
    beq a0, t0, initial_down
    li t0, 76
    beq a0, t0, initial_left
    j handle_invalid_state

    initial_up:
        li t1, 0
        j store_direction

    initial_right:
        li t1, 1
        j store_direction

    initial_down:
        li t1, 2
        j store_direction

    initial_left:
        li t1, 3

    store_direction:
        la t0, direction
        sb t1, 0(t0)

    la a0, start_from_state_line_4
    li a7, 4
    ecall

    jal get_input

    jal next_digit
    blt a0, zero, handle_invalid_state
    slli s2, a0, 3

    jal next_digit
    blt a0, zero, handle_invalid_state
    add s2, s2, a0

    jal next_digit
    li t0, -1
    bne a0, t0, handle_invalid_state

    mv a0, s2
    jal is_occupied
    bnez a0, handle_invalid_state

    la t0, apple_current_position
    sb s2, 0(t0)

    j game

# -----------------------------------------------------------
# main game loop
# displays the board and waits for exactly one command
# -----------------------------------------------------------
game:
    jal display_state

prompt_user:
    la a0, enter_move
    li a7, 4
    ecall

    jal get_input

    bnez a2, handle_invalid_move
    andi a0, a0, 223

    li t0, 87
    beq a0, t0, go_up
    li t0, 68
    beq a0, t0, go_right
    li t0, 83
    beq a0, t0, go_down
    li t0, 65
    beq a0, t0, go_left
    li t0, 88
    beq a0, t0, done

    j handle_invalid_move

go_up:
    li s0, 0
    j valid_input

go_right:
    li s0, 1
    j valid_input

go_down:
    li s0, 2
    j valid_input

go_left:
    li s0, 3

# -----------------------------------------------------------
# calculates the next head position without changing the snake
# s0 = requested direction, s1 = next head position
# s2 = 1 if food will be eaten, s3 = old snake length
# -----------------------------------------------------------
valid_input:
    la t0, direction
    lbu t1, 0(t0)
    xor t2, t1, s0
    li t3, 2
    beq t2, t3, reverse_snake

    la t0, snake_positions
    lbu s1, 0(t0)

    srli t1, s1, 3
    andi t2, s1, 7

    beqz s0, move_up
    li t0, 1
    beq s0, t0, move_right
    li t0, 2
    beq s0, t0, move_down
    j move_left

    move_up:
        beqz t1, handle_player_lose
        addi s1, s1, -8
        j check_apple_head_overlap

    move_right:
        li t0, 7
        beq t2, t0, handle_player_lose
        addi s1, s1, 1
        j check_apple_head_overlap

    move_down:
        li t0, 7
        beq t1, t0, handle_player_lose
        addi s1, s1, 8
        j check_apple_head_overlap

    move_left:
        beqz t2, handle_player_lose
        addi s1, s1, -1

# -----------------------------------------------------------
# checks growth and collisions before committing the movement
# the old tail is excluded when it is about to move away
# -----------------------------------------------------------
check_apple_head_overlap:
    li s2, 0
    la t0, apple_current_position
    lbu t1, 0(t0)
    bne s1, t1, handle_game_over
    li s2, 1

handle_game_over:
    la t0, snake_length
    lbu s3, 0(t0)

    mv t0, s3
    bnez s2, collision_start
    addi t0, t0, -1

    collision_start:
        la t1, snake_positions
        addi t1, t1, 1
        li t2, 1

    collision_loop:
        bge t2, t0, update_snake_position

        lbu t3, 0(t1)
        beq s1, t3, handle_player_lose

        addi t1, t1, 1
        addi t2, t2, 1
        j collision_loop

# -----------------------------------------------------------
# shifts the body from tail to head
# if growing, the previous tail is retained as a new segment
# -----------------------------------------------------------
update_snake_position:
    la t0, snake_positions
    addi t1, s3, -1
    add t1, t1, s2

    update_snake_body_loop:
        beqz t1, update_head
        add t2, t0, t1
        lbu t3, -1(t2)
        sb t3, 0(t2)
        addi t1, t1, -1
        j update_snake_body_loop

    update_head:
        sb s1, 0(t0)

        la t0, direction
        sb s0, 0(t0)

        beqz s2, game

snake_growth:
    addi s3, s3, 1
    la t0, snake_length
    sb s3, 0(t0)

    la t0, player_score
    lbu t1, 0(t0)
    addi t1, t1, 1
    sb t1, 0(t0)

    li t0, 8
    beq s3, t0, handle_player_won

    jal spawn_apple
    j game

# -----------------------------------------------------------
# opposite direction reverses the head-to-tail order
# no displacement, growth, or score change occurs on this turn
# -----------------------------------------------------------
reverse_snake:
    la t0, snake_positions
    la t1, snake_length
    lbu t1, 0(t1)
    addi t1, t1, -1
    add t1, t0, t1

    reverse_loop:
        bgeu t0, t1, reverse_done

        lbu t2, 0(t0)
        lbu t3, 0(t1)
        sb t3, 0(t0)
        sb t2, 0(t1)

        addi t0, t0, 1
        addi t1, t1, -1
        j reverse_loop

    reverse_done:
        la t0, direction
        sb s0, 0(t0)
        j game

# -----------------------------------------------------------
# spawns food from the original eight deterministic locations
# each position is checked against all active snake segments
# -----------------------------------------------------------
spawn_apple:
    la t0, apple_positions
    la t1, apple_index
    lbu t1, 0(t1)

    get_apple_candidate:
        addi t1, t1, 1
        andi t1, t1, 7

        add t2, t0, t1
        lbu t2, 0(t2)

        la t3, snake_positions
        la t4, snake_length
        lbu t4, 0(t4)

    spawn_apple_loop:
        beqz t4, spawn_apple_found

        lbu t5, 0(t3)
        beq t2, t5, get_apple_candidate

        addi t3, t3, 1
        addi t4, t4, -1
        j spawn_apple_loop

    spawn_apple_found:
        la t0, apple_current_position
        sb t2, 0(t0)
        la t0, apple_index
        sb t1, 0(t0)
        ret

# -----------------------------------------------------------
# draws the 8x8 board directly on LED Matrix 0
# each LED occupies one 32-bit memory-mapped register
# -----------------------------------------------------------
display_state:
    li t0, LED_MATRIX_0_BASE
    li t1, 64

    clear_grid:
        sw zero, 0(t0)
        addi t0, t0, 4
        addi t1, t1, -1
        bnez t1, clear_grid

    li t0, LED_MATRIX_0_BASE

    # display the food unless the snake has won
    la t1, apple_current_position
    lbu t2, 0(t1)
    li t3, 64
    bge t2, t3, update_grid

    slli t2, t2, 2
    add t2, t0, t2
    li t3, 0x00FF0000
    sw t3, 0(t2)

    # display every body segment in green
    update_grid:
        la t1, snake_positions
        addi t1, t1, 1

        la t2, snake_length
        lbu t2, 0(t2)
        addi t2, t2, -1
        li t5, 0x0000FF00

    update_grid_body_loop:
        beqz t2, draw_head

        lbu t3, 0(t1)
        slli t3, t3, 2
        add t4, t0, t3
        sw t5, 0(t4)

        addi t1, t1, 1
        addi t2, t2, -1
        j update_grid_body_loop

    # display the head in yellow
    draw_head:
        la t1, snake_head_position
        lbu t3, 0(t1)
        slli t3, t3, 2
        add t4, t0, t3
        li t5, 0x00FFFF00
        sw t5, 0(t4)

    # display the length and score in the console
    la a0, print_snake_length
    li a7, 4
    ecall

    la t0, snake_length
    lbu a0, 0(t0)
    li a7, 1
    ecall

    li a0, 10
    li a7, 11
    ecall

    la a0, print_score
    li a7, 4
    ecall

    la t0, player_score
    lbu a0, 0(t0)
    li a7, 1
    ecall

    li a0, 10
    li a7, 11
    ecall

    ret

# -----------------------------------------------------------
# reads console input using syscall 63
# clears old input and ignores whitespace-only reads
# a0 = first nonblank character
# a1 = address of the first nonblank character
# a2 = 1 if there is another nonblank character on the line
# -----------------------------------------------------------
get_input:
    read_input:
        la t0, input
        li t1, 256

    clear_input_loop:
        sb zero, 0(t0)
        addi t0, t0, 1
        addi t1, t1, -1
        bnez t1, clear_input_loop

    li a0, 0
    la a1, input
    li a2, 254
    li a7, 63
    ecall

    bge zero, a0, read_input

    la a1, input
    add t0, a1, a0
    sb zero, 0(t0)

    skip_blank_input:
        bgeu a1, t0, read_input
        lbu t1, 0(a1)
        li t2, 33
        bge t1, t2, input_found
        addi a1, a1, 1
        j skip_blank_input

    input_found:
        mv a0, t1
        li a2, 0
        addi t3, a1, 1

    check_extra_input:
        bgeu t3, t0, get_input_done
        lbu t4, 0(t3)
        bge t4, t2, extra_input_found
        addi t3, t3, 1
        j check_extra_input

    extra_input_found:
        li a2, 1

    get_input_done:
        ret

# -----------------------------------------------------------
# extracts the next coordinate digit
# a1 advances through the string
# a0 returns 0-7, -1 at the end, or -2 for invalid input
# -----------------------------------------------------------
next_digit:
    lbu t0, 0(a1)
    beqz t0, digit_end
    addi a1, a1, 1

    li t1, 48
    blt t0, t1, digit_separator
    li t1, 55
    bgt t0, t1, digit_separator

    addi a0, t0, -48
    ret

    digit_separator:
        li t1, 33
        blt t0, t1, next_digit
        li t1, 91
        beq t0, t1, next_digit
        li t1, 93
        beq t0, t1, next_digit
        li t1, 40
        beq t0, t1, next_digit
        li t1, 41
        beq t0, t1, next_digit
        li t1, 44
        beq t0, t1, next_digit
        li a0, -2
        ret

    digit_end:
        li a0, -1
        ret

# -----------------------------------------------------------
# validates the custom snake
# checks that segments are distinct and adjacent
# a0 returns 1 for valid or 0 for invalid
# -----------------------------------------------------------
validate_snake:
    la t0, snake_positions
    la t1, snake_length
    lbu t1, 0(t1)

    li t2, 1

    validate_segment:
        bge t2, t1, snake_valid

        add t3, t0, t2
        lbu t4, 0(t3)
        lbu t5, -1(t3)
        sub t6, t4, t5

        li a0, 8
        beq t6, a0, validate_distinct
        li a0, -8
        beq t6, a0, validate_distinct

        li a0, 1
        beq t6, a0, validate_horizontal
        li a0, -1
        bne t6, a0, snake_invalid

    validate_horizontal:
        srli a0, t4, 3
        srli a1, t5, 3
        bne a0, a1, snake_invalid

    validate_distinct:
        mv a0, t0

    duplicate_loop:
        beq a0, t3, validate_next
        lbu a1, 0(a0)
        beq a1, t4, snake_invalid
        addi a0, a0, 1
        j duplicate_loop

    validate_next:
        addi t2, t2, 1
        j validate_segment

    snake_valid:
        li a0, 1
        ret

    snake_invalid:
        li a0, 0
        ret

# -----------------------------------------------------------
# checks if a coordinate index in a0 belongs to the snake
# -----------------------------------------------------------
is_occupied:
    la t0, snake_positions
    la t1, snake_length
    lbu t1, 0(t1)

    occupied_loop:
        beqz t1, not_occupied
        lbu t2, 0(t0)
        beq a0, t2, occupied
        addi t0, t0, 1
        addi t1, t1, -1
        j occupied_loop

    occupied:
        li a0, 1
        ret

    not_occupied:
        li a0, 0
        ret

# -----------------------------------------------------------
# handles invalid input and game termination
# -----------------------------------------------------------
handle_invalid_input:
    la a0, invalid_input
    li a7, 4
    ecall
    j main

handle_invalid_state:
    la a0, invalid_state
    li a7, 4
    ecall
    j second

handle_invalid_move:
    la a0, invalid_move
    li a7, 4
    ecall
    j prompt_user

handle_player_lose:
    # no movement was committed, so the last valid board remains
    jal display_state
    la a0, game_over
    li a7, 4
    ecall
    j exit_program

handle_player_won:
    # value 64 means no food is present after the winning move
    la t0, apple_current_position
    li t1, 64
    sb t1, 0(t0)

    jal display_state
    la a0, game_win
    li a7, 4
    ecall
    j exit_program

done:
    la a0, exit_game
    li a7, 4
    ecall

exit_program:
    li a7, 10
    ecall
