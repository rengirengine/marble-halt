# marble-halt

Twelve marbles move across the background of [my website](https://canarikan.com), and a Game of Life runs behind the headings. Both are CSS animations with stepped timing, and on post pages they decelerate over 2.5 seconds until they stop. CSS has no way to slow a running animation gradually, so the deceleration is written out as separate keyframes, and this script computes those keyframes from the animations defined in `style.css`.

## Usage

```sh
elixir halt.exs path/to/style.css > halt.css
```

The output replaces the generated part of the "slow stop" section in `style.css`, which runs from `@keyframes marble-1-halt` to the end of the `@media` block after the keyframes. It has to be generated again after any change to a marble's path, duration or delay, or to the timing of the Game of Life. Elixir and its standard library are enough to run it; there are no dependencies.

## How the stop is computed

The stop lasts T = 2.5 s on screen, and its speed falls linearly from 1 to 0. After t seconds the animations have therefore advanced by

```
s(t) = t - t^2 / (2T)
```

which is T/2 = 1.25 s at the end of the stop. For each animation the script follows its state through those 1.25 s of animation time: a marble's position and spin frame, the generation of the Game of Life and the position of its spaceships. Because the animations are stepped, a state changes only at discrete moments. The script samples the animation time every 0.5 ms, locates each change by bisection and maps it to screen time with the inverse function `t = T - sqrt(T^2 - 2Ts)`. Every change becomes one keyframe, and since the generated animations use `step-end`, the intervals between keyframes grow as the motion slows.

The stop ends 1 ms of animation time before the state in which every other page starts the animations. Leaving a post therefore continues the motion forward from the frame where it stopped.

Numbers are formatted the same way as in the Python version that produced the CSS originally: rounding is half to even on the exact binary value of each float, and `-0.0` keeps its sign.

## Files

```
halt.exs                  entry point and CSS output
lib/halt/stylesheet.ex    reads the marbles, timings and keyframes from style.css
lib/halt/motion.ex        animation state over time and the search for changes
lib/halt/numbers.ex       rounding and formatting that match Python's output
```

The [blog](https://github.com/rengirengine/blog) repository contains the same program as a single file, `halt.exs`, together with the older Python version, `halt.py`.
