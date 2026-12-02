defmodule Halt.Motion do
  import Halt.Numbers, only: [round_to: 2]

  # How long the stop takes on screen, in seconds.
  @t 2.5
  # The next page picks up the motion. Stop just before its first frame.
  @gap 0.001
  # Speed falls evenly to zero, so 2.5 seconds on screen cover 1.25 seconds of motion.
  @stop @t / 2
  @ds 0.0005

  def duration, do: @t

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

  defp step(v, duration, n) do
    x = v / duration
    Integer.mod(floor(n * (x - Float.floor(x)) + 1.0e-9), n)
  end

  defp clock(start), do: fn s -> start - @gap - @t / 2 + s end

  def path_state(keyframes, duration, start) do
    clock = clock(start)

    fn s ->
      a = clock.(s)
      i = floor(a / duration)
      f = (a - i * duration) / duration
      # With alternate-reverse, the very first pass goes backwards.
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
      # The ships repeat every 70 steps, so step 69 looks the same as step -1.
      ships = if ships <= 35, do: ships, else: ships - 70
      {10 * ships, -180 * step(life.(s), life_duration, 4)}
    end
  end

  # s is time on the marble's path. Solve s = t - t²/(2T) for the time on screen.
  defp real_time(s), do: @t - :math.sqrt(max(@t * @t - 2 * @t * s, 0))

  def changes(state), do: changes(state, 0.0, [{0.0, state.(0.0)}])

  defp changes(state, s, [{t0, current} | done] = out) when s < @stop do
    s2 = min(s + @ds, @stop)

    out =
      if state.(s2) != current do
        hi = moment(state, current, s, s2, 40)
        t = real_time(hi)

        # Two changes this close look like one. Keep the later frame.
        if t - t0 < 0.001 or t < 0.017,
          do: [{t0, state.(hi)} | done],
          else: [{t, state.(hi)} | out]
      else
        out
      end

    changes(state, s2, out)
  end

  defp changes(_state, _s, out), do: Enum.reverse(out)

  defp moment(_state, _current, _lo, hi, 0), do: hi

  defp moment(state, current, lo, hi, n) do
    mid = (lo + hi) / 2

    if state.(mid) != current,
      do: moment(state, current, lo, mid, n - 1),
      else: moment(state, current, mid, hi, n - 1)
  end
end
