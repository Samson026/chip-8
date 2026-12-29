package main
import "core:crypto/x448"
import "core:fmt"
import "core:math/rand"
import "core:os"
import "core:path/filepath"

ROM_LOCATION := u16(0x200)

Chip8 :: struct {
	memory:          [4096]u8,
	pc:              u16,
	i:               u16,
	stack:           [dynamic]u16,
	registers:       [16]u8,
	delay_timer:     u8,
	sound_timer:     u8,
	display_buffer:  [2048]bool,
	waiting_for_key: u8,
}

set_pixel :: proc(chip: ^Chip8, x: int, y: int, value: bool) {
	index := y * 64 + x

	chip.display_buffer[index] = value
}

chip_8_fontset: [80]byte = {
	0xF0,
	0x90,
	0x90,
	0x90,
	0xF0, //0
	0x20,
	0x60,
	0x20,
	0x20,
	0x70, //1
	0xF0,
	0x10,
	0xF0,
	0x80,
	0xF0, //2
	0xF0,
	0x10,
	0xF0,
	0x10,
	0xF0, //3
	0x90,
	0x90,
	0xF0,
	0x10,
	0x10, //4
	0xF0,
	0x80,
	0xF0,
	0x10,
	0xF0, //5
	0xF0,
	0x80,
	0xF0,
	0x90,
	0xF0, //6
	0xF0,
	0x10,
	0x20,
	0x40,
	0x40, //7
	0xF0,
	0x90,
	0xF0,
	0x90,
	0xF0, //8
	0xF0,
	0x90,
	0xF0,
	0x10,
	0xF0, //9
	0xF0,
	0x90,
	0xF0,
	0x90,
	0x90, //A
	0xE0,
	0x90,
	0xE0,
	0x90,
	0xE0, //B
	0xF0,
	0x80,
	0x80,
	0x80,
	0xF0, //C
	0xE0,
	0x90,
	0x90,
	0x90,
	0xE0, //D
	0xF0,
	0x80,
	0xF0,
	0x80,
	0xF0, //E
	0xF0,
	0x80,
	0xF0,
	0x80,
	0x80, //F
}

load_fonts :: proc(chip: ^Chip8) {
	counter := 0
	for byte in chip_8_fontset {
		chip.memory[counter] = byte
		counter += 1
	}
}

set_array_test :: proc(chip: ^Chip8) {
	for i in 0 ..< len(chip.display_buffer) {
		if ((i / 64) % 2 == 0) {
			if ((i % 2) == 0) {
				chip.display_buffer[i] = true
			}
		} else {
			if ((i % 2) != 0) {
				chip.display_buffer[i] = true
			}
		}
	}
}

load_rom :: proc(chip: ^Chip8, rom: string) {
	handle, err := os.open(rom)

	if err != os.ERROR_NONE {
		return
	}

	defer os.close(handle)

	buf: [1024]byte
	bytes_placed := 0x00

	for {
		bytes_read, read_err := os.read(handle, buf[:])

		if read_err == .EOF {
			break
		}
		if read_err != os.ERROR_NONE {
			return
		}
		if bytes_read == 0 {
			break // end of file
		}

		chunk := buf[:bytes_read]

		copy(chip.memory[ROM_LOCATION + u16(bytes_placed):], chunk)
		bytes_placed += bytes_read
	}
}

draw_sprite :: proc(chip: ^Chip8, x: u8, y: u8, n: u8) {
	x := x % 64
	y := y % 32
	chip.registers[15] = 0
	for row in u8(0) ..< n {
		for col in u8(0) ..< 8 {
			index := (int(y) + int(row)) * 64 + (int(x) + int(col))
			if (chip.memory[int(chip.i) + int(row)] & (u8(0x80) >> col)) != 0 {
				if index >= 0 && index < len(chip.display_buffer) {
					if chip.display_buffer[index] {
						chip.registers[15] = 1
					}
					chip.display_buffer[index] = !chip.display_buffer[index]
				}
			}
		}
	}
}

read_instruction :: proc(chip: ^Chip8) {

	op_code := chip.memory[chip.pc] >> 4
	nn := chip.memory[chip.pc + 1]
	nnn := u16(chip.memory[chip.pc] & 0x0F) << 8 | u16(nn)
	x := chip.memory[chip.pc] & 0x0F
	y := (nn & 0xF0) >> 4
	n := (nn & 0x0F)


	switch op_code {

	// clear screen
	case 0x0:
		switch nn {
		case 0xE0:
			chip.display_buffer = {}
			chip.pc += 2
		case 0xEE:
			chip.pc = pop(&chip.stack)
		}

	// jump
	case 0x1:
		chip.pc = nnn

	// push subroutine
	case 0x2:
		append(&chip.stack, chip.pc + 2)
		chip.pc = nnn

	// skip
	case 0x3:
		chip.pc += 2
		if chip.registers[x] == nn {
			chip.pc += 2
		}

	case 0x4:
		chip.pc += 2
		if chip.registers[x] != nn {
			chip.pc += 2
		}

	case 0x5:
		chip.pc += 2
		if chip.registers[x] == chip.registers[y] {
			chip.pc += 2
		}

	// set
	case 0x6:
		chip.registers[x] = nn
		chip.pc += 2

	// add
	case 0x7:
		chip.registers[x] += nn
		chip.pc += 2

	case 0x8:
		switch n {
		case 0:
			chip.registers[x] = chip.registers[y]
		case 1:
			chip.registers[x] = chip.registers[x] | chip.registers[y]
		case 2:
			chip.registers[x] = chip.registers[x] & chip.registers[y]
		case 3:
			chip.registers[x] = chip.registers[x] ~ chip.registers[y]
		case 4:
			res := u16(chip.registers[x]) + u16(chip.registers[y])
			chip.registers[x] = u8(res & 0xFF)
			chip.registers[15] = 0
			if res > 255 {
				chip.registers[15] = 1
			}
		case 5:
			comp := u8(chip.registers[x] >= chip.registers[y])
			chip.registers[x] -= chip.registers[y]
			chip.registers[15] = comp
		case 7:
			comp := u8(chip.registers[y] >= chip.registers[x])
			chip.registers[x] = chip.registers[y] - chip.registers[x]
			chip.registers[15] = comp
		case 6:
			comp := chip.registers[x] & 0x1
			chip.registers[x] = chip.registers[x] >> 1
			chip.registers[15] = comp
		case 0xE:
			comp := (chip.registers[x] >> 7) & 1
			chip.registers[x] = chip.registers[x] << 1
			chip.registers[15] = comp
		}
		chip.pc += 2

	case 0x9:
		chip.pc += 2
		if chip.registers[x] != chip.registers[y] {
			chip.pc += 2
		}

	// set index register
	case 0xA:
		chip.i = nnn
		chip.pc += 2

	// jump with offset
	case 0xB:
		chip.pc = nnn + u16(chip.registers[0])

	// random
	case 0xC:
		chip.registers[x] = u8(nn) & u8(rand.uint32())
		chip.pc += 2

	// draw sprite
	case 0xD:
		draw_sprite(chip, chip.registers[x], chip.registers[y], n)
		chip.pc += 2

	// skip if
	case 0xE:
		pressed_key := get_pressed_key()
		chip.pc += 2

		switch nn {
		case 0x9E:
			if pressed_key == chip.registers[x] {
				chip.pc += 2
			}
		case 0xA1:
			if pressed_key != chip.registers[x] {
				chip.pc += 2
			}
		}

	//timers
	case 0xF:
		switch nn {
		case 0x7:
			chip.registers[x] = chip.delay_timer
		case 0x15:
			chip.delay_timer = chip.registers[x]
		case 0x18:
			chip.sound_timer = chip.registers[x]

		// Add to to index
		case 0x1E:
			chip.i += u16(chip.registers[x])
		case 0x0A:
			pressed_key := get_pressed_key()

			if pressed_key == 0x0 {

				if chip.waiting_for_key != 0 {
					chip.registers[x] = chip.waiting_for_key
					chip.waiting_for_key = 0
				} else {
					return
				}
			}


		// get font
		case 0x29:
			chip.i = u16(chip.registers[x]) * 5

		// binary coded decimal conversion
		case 0x33:
			input := chip.registers[x]
			chip.memory[chip.i] = input / 100
			chip.memory[chip.i + 1] = (input % 100) / 10
			chip.memory[chip.i + 2] = input % 10

		// Store and load memory
		case 0x55:
			for reg in 0 ..= int(x) {
				chip.memory[chip.i + u16(reg)] = chip.registers[reg]
			}
		case 0x65:
			for reg in 0 ..= int(x) {
				chip.registers[reg] = chip.memory[chip.i + u16(reg)]
			}
		}
		chip.pc += 2
	}
}
