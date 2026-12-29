package main

import "core:fmt"
import "core:os"
import rl "vendor:raylib"

set_pix :: proc(index: i32) {
	x := (index % 64) * 20
	y := (index / 64) * 20

	rl.DrawRectangle(x, y, 20, 20, rl.GREEN)
}

main :: proc() {
	// load inputs


	chip_8: Chip8
	defer delete(chip_8.stack)

	rom := os.args[1]
	load_fonts(&chip_8)
	load_rom(&chip_8, rom)
	chip_8.pc = ROM_LOCATION

	rl.InitWindow(1280, 640, "My window")

	rl.SetTargetFPS(60)

	for !rl.WindowShouldClose() {

		for i in 0 ..< 8 {
			read_instruction(&chip_8)
		}

		rl.BeginDrawing()
		rl.ClearBackground(rl.BLACK)

		for i in 0 ..< len(chip_8.display_buffer) {
			if (chip_8.display_buffer[i]) {
				set_pix(i32(i))
			}
		}

		rl.EndDrawing()

		if (chip_8.delay_timer > 0) {
			chip_8.delay_timer -= 1
		}
		if (chip_8.sound_timer > 0) {
			chip_8.sound_timer -= 1
		}
	}


	rl.CloseWindow()
}
