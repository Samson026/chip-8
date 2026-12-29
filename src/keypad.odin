package main
import rl "vendor:raylib"


KEYPAD_MAP :: [16]rl.KeyboardKey {
  0x1 = .KP_1, 0x2 = .KP_2, 0x3 = .KP_3, 0xC = .C,
  0x4 = .KP_4, 0x5 = .KP_5, 0x6 = .KP_6, 0xD = .D,
  0x7 = .KP_7, 0x8 = .KP_8, 0x9 = .KP_9, 0xE = .E,
  0xA = .A,    0x0 = .KP_0, 0xB = .B,    0xF = .F,
}

return_pressed_key :: proc() -> u8{
  for rl_key, chip_key in KEYPAD_MAP {
    if rl.IsKeyDown(rl_key) {
      return u8(chip_key)
    }
  }
  return 0x0
}
