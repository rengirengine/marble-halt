defmodule Halt.Stylesheet do
  # The stylesheet numbers the marbles from 1. The first gap ends the list.
  def marbles(style) do
    Stream.iterate(1, &(&1 + 1))
    |> Enum.take_while(fn n -> Regex.match?(~r/^\.marbles i:nth-child\(#{n}\) \{/m, style) end)
    |> Enum.map(fn n ->
      body = rule(style, ".marbles i:nth-child(#{n})")
      {n, timing("marble-#{n}", body), timing("marble-spin", body)}
    end)
  end

  # The base rules start at the left margin in style.css.
  def rule(style, selector) do
    [_, body] = Regex.run(~r/^#{Regex.escape(selector)} \{([^}]*)\}/m, style)
    body
  end

  # With a delay of -2s, the first frame is already two seconds into the loop.
  def timing(name, body) do
    [_, entry] = Regex.run(~r/(?<![\w-])#{Regex.escape(name)} ([^,;]*)/, body)

    case Regex.scan(~r/(-?[\d.]+)s\b/, entry, capture: :all_but_first) do
      [[duration]] -> {number(duration), 0.0}
      [[duration], [delay] | _] -> {number(duration), 0.0 - number(delay)}
    end
  end

  # The step count here applies up to the next keyframe.
  def keyframes(style, name) do
    [_, body] = Regex.run(~r/@keyframes #{Regex.escape(name)} \{(.*?)\n\}/s, style)
    frame = ~r/([\d.]+)%\{translate:([-\d.]+)em ([-\d.]+)em(?:;animation-timing-function:steps\((\d+)\))?\}/

    for [_, offset, x, y | steps] <- Regex.scan(frame, body) do
      steps =
        case steps do
          [n] when n != "" -> String.to_integer(n)
          _ -> nil
        end

      {number(offset) / 100, number(x), number(y), steps}
    end
  end

  defp number("-" <> rest), do: -number(rest)
  defp number("." <> _ = s), do: number("0" <> s)

  defp number(s) do
    {value, _rest} = Float.parse(s)
    value
  end
end
