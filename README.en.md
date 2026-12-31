<p align="center">
  <img src="docs/banner.png" alt="MacStats: Notchi, the notch with a face, and friends" width="100%">
</p>

<p align="center"><a href="README.md">Deutsche Version</a></p>

# Hi, I'm Notchi! 👋

The notch on your MacBook just hangs around all day. **MacStats** finally gives it a job: it widens the notch to the left and right and shows live how your Mac is doing. Little characters help out. They sleep when nothing is going on and sweat when your Mac works hard.

<p align="center"><img src="docs/notch-standard.png" alt="Extended notch with CPU, GPU, RAM and memory pressure" width="760"></p>

## Features

- **Nine live values:** CPU, GPU, RAM, memory pressure, temperature, fans, network, disk and battery.
- **Your layout:** drag each value to the left, to the right, or hide it.
- **Four styles:** number, ring, bar or graph, set per value.
- **Details on click:** click the notch to open cards with history.
- **Hand-drawn icons:** three matching characters per value, plus animals, SF Symbols, emoji and your own images.

<p align="center"><img src="docs/icons.png" alt="All MacStats characters" width="700"></p>

## Install

1. Download `MacStats-1.0-alpha.zip` from the [releases page](https://github.com/Dev-Doni/MacStats/releases) and unzip it.
2. Move `MacStats.app` to Applications and open it.
3. macOS blocks it the first time because it is not notarized by Apple. Go to **System Settings > Privacy & Security** and click **Open Anyway**.

You need a MacBook with a notch, an Apple chip, and macOS 26 or later. To build it yourself, install Xcode and run `zsh bauen.sh`.

## Good to know

This is an alpha, tested only on a MacBook Pro with M2 Max and macOS 27.3. The interface is German only for now. Temperature and fan readings use private Apple interfaces and may break with a macOS update. MacStats sends no data to the internet.

## License

[MIT](LICENSE). MacStats is an independent project and is not affiliated with Apple.
