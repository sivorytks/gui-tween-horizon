// SPDX-License-Identifier: MIT
use gui_tween_core::Ease;

fn main() {
    for e in Ease::ALL {
        let mut line = String::from(e.name());
        for i in 0..=200 {
            let t = i as f32 / 200.0;
            line.push_str(&format!(" {:x}", e.apply(t).to_bits()));
        }
        println!("{line}");
    }
}
