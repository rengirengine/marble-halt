defmodule Halt.Motion do
  import Halt.Numbers, only: [round_to: 2]

  # Duration of the stop on screen, in seconds.
  @t 2.5
  # Every other page starts the animations in the same state. The stop ends
  # 1 ms of animation time before that state, so going from a post to another
  # page continues the motion forward.
  @gap 0.001
  # The speed falls linearly from 1 to 0 during @t, which means the stop
  # covers only @t / 2 seconds of the original animation.
  @stop @t / 2
  # Sampling step, in animation time, for the search for state changes.
  @ds 0.0005

  def duration, do: @t

  # Position of a marble at progress p (0 to 1) along its path. Between two
  # keyframes it moves in n equal jumps, like steps(n) in CSS; the 1.0e-9
  # absorbs floating-point error exactly at a step boundary.
  defp at([{o0, x0, y0, n}, {o1, x1, y1, _} = next | rest], p) do
    if o0 <= p and p < o1 do
      q = (p - o0) / (o1 - o0)
      e = floor(n * q + 1.0e-9) / n
      {round_to(x0 + (x1 - x0) * e, 2), round_to(y0 + (y1 - y0) * e, 2)}
    else
      at([next | rest], p)
    end
  end

  defp at([{_offset, x, y, _steps}], _p), do: {x, y}

  # Frame index (0 to n - 1) of a looping steps(n) animation at time v.
  defp step(v, duration, n) do
    x = v / duration
    Integer.mod(floor(n * (x - Float.floor(x)) + 1.0e-9), n)
  end

  # Animation time at moment s of the stop. Over the stop it runs from
  # start - @gap - @t / 2 to start - @gap.
  defp clock(start), do: fn s -> start - @gap - @t / 2 + s end

  def path_state(keyframes, duration, start) do
    clock = clock(start)

    fn s ->
      a = clock.(s)
      i = floor(a / duration)
      f = (a - i * duration) / duration
      # The marbles use alternate-reverse, so passes with an even index,
      # the first one included, run backwards.
      at(keyframes, if(rem(i, 2) == 0, do: 1 - f, else: f))
    end
  end

  def spin_state(period, start) do
    clock = clock(start)
    fn s -> step(clock.(s), period, 8) end
  end

  def life_state({life_duration, life_start}, {fly_duration, fly_start}) do
    life = clock(life_start)
    fly = clock(fly_start)

    fn s ->
      ships = step(fly.(s), fly_duration, 70)
      # The fly animation loops every 70 steps (10px each), so step 69 is the
      # same picture as step -1. Steps past the middle are written as
      # negative offsets. The Game of Life itself has four generations,
      # stacked 180px apart in the background image.
      ships = if ships <= 35, do: ships, else: ships - 70
      {10 * ships, -180 * step(life.(s), life_duration, 4)}
    end
  end

  # Inverse of s(t) = t - t^2 / (2T): the screen time t at which the stop has
  # covered s seconds of animation.
  defp real_time(s), do: @t - :math.sqrt(max(@t * @t - 2 * @t * s, 0))

  # Walks through the stop in steps of @ds and returns {screen time, state}
  # for every change of state. Each change is located exactly by bisection.
  def changes(state), do: changes(state, 0.0, [{0.0, state.(0.0)}])

  defp changes(state, s, [{t0, current} | done] = out) when s < @stop do
    s2 = min(s + @ds, @stop)

    out =
      if state.(s2) != current do
        hi = moment(state, current, s, s2, 40)
        t = real_time(hi)

        # A browser cannot show two changes less than 1 ms apart, or any
        # change in the first 17 ms (one frame at 60 Hz), so these are merged
        # and the later state is kept.
        if t - t0 < 0.001 or t < 0.017,
          do: [{t0, state.(hi)} | done],
          else: [{t, state.(hi)} | out]
      else
        out
      end

    changes(state, s2, out)
  end

  defp changes(_state, _s, out), do: Enum.reverse(out)

  # Bisection for the moment the state changes between lo and hi. Forty
  # halvings of @ds leave an error far below a microsecond.
  defp moment(_state, _current, _lo, hi, 0), do: hi

  defp moment(state, current, lo, hi, n) do
    mid = (lo + hi) / 2

    if state.(mid) != current,
      do: moment(state, current, lo, mid, n - 1),
      else: moment(state, current, mid, hi, n - 1)
  end
end
