# marble-halt

Twelve marbles move across the background of [my website](https://canarikan.com). Behind the headings, Conway's Game of Life advances one generation at a time. Both are CSS animations with stepped timing that decelerate to a halt over 2.5 seconds on post pages. Because running animations cannot be slowed gradually in CSS, the deceleration is encoded as explicit keyframes. I use this script to compute those keyframes from the animations defined in `style.css`.

## Usage

```sh
elixir halt.exs path/to/style.css > halt.css
```

Replace the generated part of the "slow stop" section in `style.css` with the contents of `halt.css`. That part begins at `@keyframes marble-1-halt` and ends with the `@media` block that follows the keyframes. Run the script again after you change the paths or timing of the marbles, or the timing of the Game of Life. The script requires only Elixir and its standard library.

## How the stop is computed

Let T denote the duration of the stop in screen time, the time that the reader experiences. During the stop, the playback speed of the animations decreases linearly from full speed to zero. After t seconds of screen time, the animations have advanced by s(t) seconds of animation time, where

```
s(t) = t - t^2 / (2T)
```

At the end of the stop, this value reaches half of T, or 1.25 seconds. The state of the animations is traced through those 1.25 seconds of animation time. For the marbles, the state consists of their positions and spin frames. The state of the Game of Life comprises the current generation and the positions of its spaceships.

Since the timing is stepped, the state changes only at discrete moments. These moments are located by sampling the animation time at intervals of 0.5 milliseconds and refining the detected changes by bisection. Their screen times are obtained from the inverse function `t = T - sqrt(T^2 - 2Ts)`. One keyframe is generated per change. Under `step-end` timing, the generated animations hold the current state until the next keyframe. The intervals between keyframes lengthen as the motion slows.

The stop ends one millisecond of animation time before the state in which the animations begin on all other pages. As a result, readers who leave a post see the motion resume on the next page from the frame at which it stopped.

Numbers are formatted in the same way as in the Python script that I originally used to generate the CSS. They are rounded half to even on the basis of their exact binary floating-point values. Negative zero keeps its sign and is printed as `-0.0`.

## Files

```
halt.exs                  entry point and CSS output
lib/halt/stylesheet.ex    parsing of the animation definitions in style.css
lib/halt/motion.ex        animation state over time and detection of state changes
lib/halt/numbers.ex       rounding and formatting of numbers
```

In the [blog](https://github.com/rengirengine/blog) repository, I keep the same program as a single file, `halt.exs`, together with the older Python version, `halt.py`.
