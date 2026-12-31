# Fractals.sh

A terminal screensaver that draws animated fractals, written in bash and inspired by [pipes.sh](https://github.com/pipeseroni/pipes.sh). It comes with seven fractals, and you can add your own by describing them as [L-systems](#l-system).

![All seven fractals being drawn and erased in turn, in rainbow colors](assets/demo.gif)

To use it as a screensaver, let it cycle through all the fractals:

```sh
fractals.sh --cycle --reverse --gradient
```

The recording above adds `--frame-rate 500` to go faster than the default of 20.

## Requirements

- bash 4.3 or later
- `awk`, `tput` and `stty`, which macOS and most Linux systems already have
- A terminal that supports UTF-8, and truecolor if you want to use `--gradient`

macOS comes with bash 3.2, which is too old. You can install a newer one with [Homebrew](https://brew.sh):

```sh
brew install bash
```

Then open a new terminal and run `bash --version`. If it still shows 3.2, put Homebrew's `bin` folder (`/opt/homebrew/bin` on Apple silicon, `/usr/local/bin` on Intel) before `/bin` in your `PATH`.

## Installation

The program is just a shell script, so to use it you just need to give it execute permissions and add it to your `PATH`. If you want to install it system-wide, you can use the provided Makefile:

```sh
git clone https://github.com/LucasAmion/fractals.sh.git
cd fractals.sh
sudo make install
```

This installs the script and its man page under `/usr/local`. You can also override the install location using the `PREFIX` variable.

To uninstall, run `make uninstall` with the same `PREFIX`, and with `sudo` if you used it to install.

You can also install from the `.deb`, `.rpm` or `.pkg.tar.zst` packages in the [Releases](https://github.com/LucasAmion/fractals.sh/releases) page.

## Options

```
fractals.sh [OPTIONS] [FRACTAL]
fractals.sh [OPTIONS] < definition.lsys
```

`FRACTAL` can be `hilbert` (the default), `levy`, `carpet`, `triangle`, `snowflake`, `antisnowflake`, `gosper` or `random`.

| Option | Description |
| --- | --- |
| `-h`, `--help` | Show the help, which includes a description of each fractal. |
| `-o`, `--order N` | Level of detail, from 0 to 8. It is lowered if the drawing doesn't fit the terminal. Default: the highest that fits. |
| `-c`, `--color COLOR` | `default`, `red`, `green`, `yellow`, `blue`, `magenta`, `cyan` or `random`. |
| `-g`, `--gradient` | Draw with a rainbow gradient instead of a single color. |
| `-l`, `--line-type TYPE` | `light` (default), `heavy`, `rounded`, `double` or `ascii`. `triangle`, `snowflake`, `antisnowflake` and `gosper` only support `light` and `ascii`. |
| `-s`, `--segment-length N` | Length of each segment. Default: the longest that fits, or the shortest possible with `--print`. |
| `-f`, `--frame-rate N` | Animation speed in characters per second, from 1 to 5000. Default: 20. |
| `-i`, `--instant` | Draw the whole fractal at once, without animation. |
| `-p`, `--print` | Print the fractal as plain output and exit. Used automatically when the output is piped or redirected. Default order: 2. |
| `-C`, `--cycle` | Draw every fractal in turn, then start over. |
| `-r`, `--reverse` | Erase each fractal in reverse once it is finished, then draw again. |

`--cycle` and `--reverse` can't be combined with `--instant` or `--print`.

Some examples:

```sh
fractals.sh --order 3 --color cyan hilbert
fractals.sh --line-type rounded --frame-rate 100 levy
fractals.sh --print --order 3 gosper > gosper.txt
```

After installing, `man fractals.sh` has the full reference.

## Controls

| Key | Action |
| --- | --- |
| `←` / `→` | Previous / next fractal |
| `↑` / `↓` | Increase / decrease the order |
| `+` / `-` | Speed up / slow down |
| `c` | Change the color |
| `g` | Turn the gradient on or off |
| `p` | Pause or resume |
| `r` | Restart the drawing |
| `q` | Quit |

## Gallery

You can print any of these with `fractals.sh --print` and its name.

**`hilbert`**: the Hilbert curve, described by David Hilbert in 1891. Its turns gradually fill a square.

```
╷ ┌───┐ ┌───┐ ╷
└─┘ ┌─┘ └─┐ └─┘
┌─┐ └─┐ ┌─┘ ┌─┐
│ └───┘ └───┘ │
└─┐ ┌─────┐ ┌─┘
┌─┘ └─┐ ┌─┘ └─┐
│ ┌─┐ │ │ ┌─┐ │
└─┘ └─┘ └─┘ └─┘
```

**`levy`**: the Lévy C curve, named after Paul Lévy. It curls into the shape of a C.

```
  ┌───┐               ┌───┐
┌─┘   ╵               ╵   └─┐
│                           │
├─╴                       ╶─┤
│                           │
└─┐ ┌─┐     ┌───┐     ┌─┐ ┌─┘
  └─┼─┘     │   │     └─┼─┘
    └─┐   ╷ └─┬─┘ ╷   ┌─┘
      └───┴───┴───┴───┘
```

**`carpet`**: the Sierpinski carpet. Each square is divided into nine and loses the one in the center.

```
        ┌─┐
      ┌─┤ ├─┐
    ┌─┴─┼─┼─┴─┐
  ┌─┼─┬─┘ └─┬─┼─┐
╶─┤ ├─┤     ├─┤ ├─╴
  └─┼─┴─┐ ┌─┴─┼─┘
    └─┬─┼─┼─┬─┘
      └─┤ ├─┘
        └─┘
```

**`triangle`**: the Sierpinski triangle. Each triangle loses its center, leaving three smaller copies.

```
        •
       ╱ ╲
      •───•
     ╱ ╲ ╱ ╲
    •───•───•
   ╱ ╲     ╱ ╲
  •───•   •───•
 ╱ ╲ ╱ ╲ ╱ ╲ ╱ ╲
•───•───•───•───•
```

**`snowflake`**: the Koch snowflake. Every side grows a smaller triangle pointing outward.

```
                  •
                 ╱ ╲
            •───•   •───•
             ╲         ╱
      •       •       •       •
     ╱ ╲     ╱         ╲     ╱ ╲
•───•   •───•           •───•   •───•
 ╲                                 ╱
  •                               •
 ╱                                 ╲
•───•                           •───•
     ╲                         ╱
      •                       •
     ╱                         ╲
•───•                           •───•
 ╲                                 ╱
  •                               •
 ╱                                 ╲
•───•   •───•           •───•   •───•
     ╲ ╱     ╲         ╱     ╲ ╱
      •       •       •       •
             ╱         ╲
            •───•   •───•
                 ╲ ╱
                  •
```

**`antisnowflake`**: the Koch snowflake with its triangles pointing inward.

```
                  •
                 ╱ ╲
                •   •
                 ╲ ╱
              •───•───•
             ╱         ╲
            •           •
             ╲         ╱
              •───•───•
                 ╱ ╲
                •   •
                 ╲ ╱
      •───•   •───•───•   •───•
     ╱     ╲ ╱   ╱ ╲   ╲ ╱     ╲
    •       •───•   •───•       •
     ╲       ╲         ╱       ╱
  •───•       •       •       •───•
 ╱   ╱ ╲     ╱         ╲     ╱ ╲   ╲
•───•   •───•           •───•   •───•
```

**`gosper`**: the Gosper curve, or flowsnake, discovered by Bill Gosper. It fills a region that has a fractal border.

```
            •───────•
             ╲       ╲
  •───────•   •───•   •
   ╲       ╲     ╱   ╱
    •───•   •───•   •   •───•
       ╱             ╲   ╲   ╲
  •───•   •───────•   ╲   •   ╲
 ╱         ╲       ╲   ╲ ╱
•   •───•   •───•   •   •
 ╲   ╲   ╲     ╱   ╱
  ╲   •   •───•   •   •───•
   ╲ ╱             ╲ ╱   ╱
    •   •───────•   •   ╱
         ╲       ╲     ╱
          •───•   •───•
             ╱
        ╶───•
```

## L-system

An L-system, or Lindenmayer system, describes a shape as text. The biologist Aristid Lindenmayer introduced them in 1968 to model how plants grow. Each one has two parts:

- An **axiom**: the text you start with.
- **Rules**: what to replace each symbol with.

In each round, every symbol that has a rule is replaced at the same time. After a few rounds, the resulting text is read from left to right as drawing instructions. Because the same rules are applied again and again, the shape repeats itself at smaller and smaller scales, which is what makes it a fractal.

### How fractals.sh uses them

Every fractal in the program is an L-system that uses these symbols:

| Symbol | Meaning |
| --- | --- |
| `F`, `G` | Draw one segment forward |
| `f`, `g` | Move one segment forward without drawing |
| `+` | Turn clockwise |
| `-` | Turn counterclockwise |
| `A` to `E` | Draw nothing; they only exist to be replaced |

For example, this is the Hilbert curve, which turns 90° each time:

```
axiom: A
A → +BF-AFA-FB+
B → -AF+BFB+FA-
```

```
order 0     order 1     order 2

╷ ╷         ╶─┐ ┌─╴     ╷ ┌───┐ ┌───┐ ╷
└─┘         ┌─┘ └─┐     └─┘ ┌─┘ └─┐ └─┘
            │ ┌─┐ │     ┌─┐ └─┐ ┌─┘ ┌─┐
            └─┘ └─┘     │ └───┘ └───┘ │
                        └─┐ ┌─────┐ ┌─┘
                        ┌─┘ └─┐ ┌─┘ └─┐
                        │ ┌─┐ │ │ ┌─┐ │
                        └─┘ └─┘ └─┘ └─┘
```

### Drawing your own

You can write an L-system in a text file and pass it to the program. As an example, this repository includes the Peano curve in [examples/peano.lsys](examples/peano.lsys):

```ini
# Peano curve, described by Giuseppe Peano in 1890
axiom=A
A=AFBFA+F+BFAFB-F-AFBFA
B=BFAFB-F-AFBFA+F+BFAFB
turn_angle=90
initial_angle=0
initial_x=0.0
initial_y=0.0
scale=(2 8 26 80 242 728 2186 6560 19682)
```

To draw it, run this from the project folder:

```sh
./fractals.sh < examples/peano.lsys
```

You can also pipe it in, and add any of the usual options:

```sh
cat examples/peano.lsys | ./fractals.sh --gradient
```

To draw your own, copy that file and change its fields. Arrays, like `scale` in this example, need nine values: one for each order from 0 to 8. These are the available fields:

| Field | Description |
| --- | --- |
| `axiom` | The starting text. Required. |
| `A`, `B`, `C`, `D`, `E`, `F`, `G`, `f`, `g` | The rule for that symbol. Without a rule, `A` to `E` are removed and the others stay as they are. |
| `turn_angle` | Degrees to turn for each `+` or `-`: `90` (default) or `60`. For 120° turns, use `60` and write `++` or `--`. |
| `initial_angle` | Starting direction, in degrees clockwise from facing right. Must be a multiple of `turn_angle`. Default: `0`. |
| `initial_x`, `initial_y` | Starting point, measured from the top left corner. If scalar, it's a fraction of the drawing's size, so `initial_y=1.0` is the bottom edge. If array, it's the exact position for each order measured in number of segments. Default: `0.0`. |
| `scale` | How much the size of the fractal increases when keeping the segment length constant. If scalar, it is just a factor to multiply the size at each order, if it is an array, it is the exact size for each order, measured in number of segments. Required, unless you set `scale_x` and `scale_y` to give the width and height separately. |

## Contributing

Contributions are welcome, especially new fractals. If it can be drawn with 60°, 90° or 120° turns and without branching, it can probably be added with a few lines.

To add one:

1. **Try it as a file first**, as described in [Drawing your own](#drawing-your-own). Printing it at several orders is a quick way to check it:

   ```sh
   ./fractals.sh --print --order 2 < my-fractal.lsys
   ```

   If part of the drawing is cut off or it isn't centered, check `scale`, `initial_x` and `initial_y`.
2. **Add its name** to the `fractals` list near the top of [fractals.sh](fractals.sh).
3. **Add its definition** to the `case $fractal_name in` block in the same file. The fields are the same as in your file, so you can use `hilbert` as a template.
4. **Document it** in the `show_help` function, in the [man page](fractals.sh.6) and in this README, including the [Gallery](#gallery).
5. **Open a pull request**, ideally with the output of `--print` so everyone can see it.

Bug reports, fixes and other ideas are also welcome in the [issues](https://github.com/LucasAmion/fractals.sh/issues).

## License

Fractals.sh is available under the [MIT License](LICENSE).
