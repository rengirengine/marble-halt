defmodule Halt.Stylesheet do
  # The marbles are the rules .marbles i:nth-child(1), (2), ... in style.css.
  # The list ends at the first number without a rule.
  def marbles(style) do
    Stream.iterate(1, &(&1 + 1))
    |> Enum.take_while(fn n -> Regex.match?(~r/^\.marbles i:nth-child\(#{n}\) \{/m, style) end)
    |> Enum.map(fn n ->
      body = rule(style, ".marbles i:nth-child(#{n})")
      {n, timing("marble-#{n}", body), timing("marble-spin", body)}
    end)
  end

  # Body of the top-level rule for a selector. The pattern is anchored at the
  # start of a line, so the indented copies inside @media blocks do not match.
  def rule(style, selector) do
    [_, body] = Regex.run(~r/^#{Regex.escape(selector)} \{([^}]*)\}/m, style)
    body
  end

  # {duration, start} of the named animation in an animation shorthand. A
  # negative delay starts the loop part of the way through, so -2s gives a
  # start of 2.0. The start is computed as 0.0 - delay because a delay of 0s
  # would otherwise give -0.0.
  def timing(name, body) do
    [_, entry] = Regex.run(~r/(?<![\w-])#{Regex.escape(name)} ([^,;]*)/, body)

    case Regex.scan(~r/(-?[\d.]+)s\b/, entry, capture: :all_but_first) do
      [[duration]] -> {number(duration), 0.0}
      [[duration], [delay] | _] -> {number(duration), 0.0 - number(delay)}
    end
  end

  # Keyframes of a marble path as {offset, x, y, steps}, with the offset as a
  # fraction. steps is the n of steps(n) on that keyframe, which applies until
  # the next keyframe, or nil if the keyframe has none.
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

  # CSS numbers may omit the zero before the decimal point: ".5", "-.25".
  defp number("-" <> rest), do: -number(rest)
  defp number("." <> _ = s), do: number("0" <> s)

  defp number(s) do
    {value, _rest} = Float.parse(s)
    value
  end
end
