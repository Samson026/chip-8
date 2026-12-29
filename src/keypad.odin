package main
import "core:fmt"
import rl "vendor:raylib"


KEYPAD_MAP :: [16]rl.KeyboardKey {
	0x1 = .ONE,
	0x2 = .TWO,
	0x3 = .THREE,
	0xC = .FOUR,
	0x4 = .Q,
	0x5 = .W,
	0x6 = .E,
	0xD = .R,
	0x7 = .A,
	0x8 = .S,
	0x9 = .D,
	0xE = .F,
	0xA = .Z,
	0x0 = .X,
	0xB = .C,
	0xF = .V,
}

get_pressed_key :: proc() -> u8 {
	fmt.println("Checking for pressed key...")
	for rl_key, chip_key in KEYPAD_MAP {
		fmt.println("Checking key: ", rl_key)
		if rl.IsKeyDown(rl_key) {
			fmt.println("Key pressed: ", rl_key)
			return u8(chip_key)
		}
	}
	return 0x0
}
