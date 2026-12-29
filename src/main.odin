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
  rom := os.args[1]

  load_rom(&chip_8, rom)
  chip_8.pc = ROM_LOCATION
  
  rl.InitWindow(1280, 640, "My window")

  rl.SetTargetFPS(60)

  for !rl.WindowShouldClose() {
    read_instruction(&chip_8)

    rl.BeginDrawing()
    rl.ClearBackground(rl.BLACK)

    for i in 0..<len(chip_8.display_buffer) {
      if (chip_8.display_buffer[i]) {
        set_pix(i32(i))
        fmt.println("setting pix")
      }
    }

    rl.EndDrawing()
    chip_8.pc += 2
  }

  rl.CloseWindow()
}
