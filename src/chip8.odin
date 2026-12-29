package main
import "core:path/filepath"
import "core:fmt"
import "core:os"

ROM_LOCATION := u16(0x200)

Chip8 :: struct {
  memory: [4096]u8,

  pc: u16,
  i: u16,
  stack: [dynamic]u16,
  registers: [16]u8,
  delay_timer: u8,
  sound_timer: u8,
  
  display_buffer: [2048]bool
}

set_pixel :: proc(chip: ^Chip8, x: int, y: int, value: bool) {
  index := y * 64 + x

  chip.display_buffer[index] = value
}

chip_8_fontset: [80]byte = {
    0xF0, 0x90, 0x90, 0x90, 0xF0, //0
    0x20, 0x60, 0x20, 0x20, 0x70, //1
    0xF0, 0x10, 0xF0, 0x80, 0xF0, //2
    0xF0, 0x10, 0xF0, 0x10, 0xF0, //3
    0x90, 0x90, 0xF0, 0x10, 0x10, //4
    0xF0, 0x80, 0xF0, 0x10, 0xF0, //5
    0xF0, 0x80, 0xF0, 0x90, 0xF0, //6
    0xF0, 0x10, 0x20, 0x40, 0x40, //7
    0xF0, 0x90, 0xF0, 0x90, 0xF0, //8
    0xF0, 0x90, 0xF0, 0x10, 0xF0, //9
    0xF0, 0x90, 0xF0, 0x90, 0x90, //A
    0xE0, 0x90, 0xE0, 0x90, 0xE0, //B
    0xF0, 0x80, 0x80, 0x80, 0xF0, //C
    0xE0, 0x90, 0x90, 0x90, 0xE0, //D
    0xF0, 0x80, 0xF0, 0x80, 0xF0, //E
    0xF0, 0x80, 0xF0, 0x80, 0x80  //F
}

set_array_test :: proc(chip: ^Chip8) {
  for i in 0..<len(chip.display_buffer) {
    if ((i / 64) % 2 == 0) {
      if ((i % 2) == 0) {
        chip.display_buffer[i] = true
      }
    } 
    else {
      if ((i % 2) != 0) {
        chip.display_buffer[i] = true
      }
    }
  }
}

load_rom :: proc(chip: ^Chip8, rom: string) {
  handle, err := os.open(rom)

  if err != os.ERROR_NONE {
    fmt.println("Failed to open file")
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
      fmt.println("Error reading:", read_err)
      return
    }
    if bytes_read == 0 {
      break // end of file
    }

    chunk := buf[:bytes_read]

    copy(chip.memory[ROM_LOCATION+u16(bytes_placed):], chunk)
    bytes_placed += 0x01
  }
}

draw_sprite :: proc(chip: ^Chip8, x: u8, y: u8, n: u8) {
  fmt.println("in draw")
  x := x % 64
  y := y % 32
  for row in u8(0)..<n {
    for col in u8(0)..<8 {
      index := (y + row) * 64 + (x + col)
      if (chip.memory[int(chip.i)+ int(row)] & (u8(0x80) >> col)) != 0 {
        chip.display_buffer[index] = true
        fmt.println("Set to true")
      }
      else {
        chip.display_buffer[index] = false
        fmt.println("Set to true")  
      }
    }
  }  
}

read_instruction :: proc(chip: ^Chip8) {
  
  op_code := chip.memory[chip.pc] >> 4
  nn := chip.memory[chip.pc + 1]
  nnn := u16(chip.memory[chip.pc] & 0x0F) << 8 | u16(nn)
  x := chip.memory[chip.pc] & 0x0F
  y := (nn & 0xF0) >> 8
  n := (nn & 0x0F)

  fmt.println("Reading instrution \n", op_code)

  switch op_code {

    // clear screen
    case 0x0:
      fmt.println("Case 0x0: clear screen")
      if nn == 0xE0 { 
        chip.display_buffer = {} 
      }

    // jump
    case 0x1:
      fmt.println("Case 0x1: jump")
      chip.pc = nnn
    
    // set
    case 0x6:
      fmt.println("Case 0x6: set register")
      chip.registers[x] = nn

    // add
    case 0x7:
      fmt.println("Case 0x7: add to register")
      chip.registers[x] += nn

    // set index register
    case 0xA:
      fmt.println("Case 0xA: set index register")
      chip.i = nnn

    // draw sprite
    case 0xD:
      fmt.println("Case 0xD: draw sprite")
      draw_sprite(chip, x, y, n)
  }
}
