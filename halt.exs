Code.require_file("lib/halt/numbers.ex", __DIR__)
Code.require_file("lib/halt/motion.ex", __DIR__)
Code.require_file("lib/halt/stylesheet.ex", __DIR__)

defmodule Halt do
  @moduledoc """
  Generates the CSS that stops the blog's background animations on post pages.

  The marbles and the Game of Life behind the page move in discrete steps.
  On a post the interval between two steps grows until nothing moves any
  more. This script reads the running animations from style.css and computes
  the keyframes of that slowdown.

      elixir halt.exs style.css > halt.css

  The output replaces the generated keyframes in the "slow stop" section of
  style.css, and it has to be generated again whenever a marble path or
  timing changes.
  """

  import Halt.Motion, only: [changes: 1, life_state: 2, path_state: 3, spin_state: 2]
  import Halt.Numbers, only: [fixed: 2, round_to: 2]
  import Halt.Stylesheet, only: [keyframes: 2, marbles: 1, rule: 2, timing: 2]

  @t Halt.Motion.duration()
  # The pseudo-elements that carry the Game of Life background.
  @life ":is(.sidebar h2, .title p, .switch .caption)::before"

  def main([path]), do: path |> File.read!() |> css() |> IO.write()

  def main(_) do
    IO.puts(:stderr, "usage: elixir halt.exs style.css > halt.css")
    System.halt(1)
  end

  @doc "Returns the keyframes and rules of the stop, computed from the contents of style.css."
  def css(style) do
    marbles = marbles(style)
    spins = marbles |> Enum.map(fn {_n, _path, spin} -> spin end) |> Enum.uniq() |> Enum.sort()
    names = Map.new(spins, &{&1, spin_name(&1)})
    life_rule = rule(style, @life)

    paths =
      for {n, {duration, start}, _spin} <- marbles do
        frames = changes(path_state(keyframes(style, "marble-#{n}"), duration, start))
        emit("marble-#{n}-halt", frames, fn {x, y} -> "translate:#{em(x)} #{em(y)}" end)
      end

    spin_blocks =
      for {period, start} = spin <- spins do
        emit(names[spin], changes(spin_state(period, start)), fn
          0 -> "background-position-x:0"
          step -> "background-position-x:#{-step}em"
        end)
      end

    life =
      emit("life-halt", changes(life_state(timing("life", life_rule), timing("fly", life_rule))), fn
        {x, y} -> "background-position:#{px(x)} #{px(y)},0 #{px(y)}"
      end)

    rules =
      for {n, _path, spin} <- marbles do
        "  :root:has(.post-head) .marbles i:nth-child(#{n}) {\n" <>
          "    animation: marble-#{n}-halt #{seconds(@t)}s step-end forwards,\n" <>
          "               #{names[spin]} #{seconds(@t)}s step-end forwards;\n  }"
      end

    [
      Enum.join(paths ++ spin_blocks ++ [life], "\n\n"),
      "\n\n@media (prefers-reduced-motion: no-preference) {\n",
      "  :root:has(.post-head) #{@life} {\n",
      "    animation: life-halt #{seconds(@t)}s step-end forwards;\n  }\n\n",
      Enum.join(rules, "\n\n"),
      "\n}\n"
    ]
  end

  # One @keyframes block. The animations run with step-end, so every keyframe
  # holds its state until the next one. If the last change comes before 100%,
  # the final state is repeated there.
  defp emit(name, frames, format) do
    {last_t, last} = List.last(frames)
    lines = for {t, state} <- frames, do: "  #{pct(t)}%{#{format.(state)}}"
    lines = if pct(last_t) == "100", do: lines, else: lines ++ ["  100%{#{format.(last)}}"]
    Enum.join(["@keyframes #{name} {" | lines] ++ ["}"], "\n")
  end

  # Every distinct {period, start} pair among the spinning marbles gets its own
  # keyframes, and the name encodes both numbers.
  defp spin_name({period, start}) do
    suffix = if start == 0, do: "", else: "-#{round_to(start * 100, 0)}"
    "spin-halt-#{round_to(period * 10, 0)}" <> suffix
  end

  # The formatters below write numbers the way the rest of style.css does:
  # no trailing zeros and no zero before the decimal point (.5em, 12.5%).
  defp pct(t) do
    case trim_zeros(fixed(t / @t * 100, 3)) do
      "0." <> rest -> "." <> rest
      v -> v
    end
  end

  defp em(v) do
    s =
      case v |> fixed(2) |> trim_zeros() do
        "-0." <> rest -> "-." <> rest
        "0." <> rest -> "." <> rest
        s -> s
      end

    if s in ["", "-"], do: "0em", else: s <> "em"
  end

  defp px(0), do: "0"
  defp px(v), do: "#{v}px"

  # Prints T as Python's {:g} format does, which is enough for a constant
  # such as 2.5.
  defp seconds(t) when t == trunc(t), do: Integer.to_string(trunc(t))
  defp seconds(t), do: Float.to_string(t)

  defp trim_zeros(s), do: s |> String.trim_trailing("0") |> String.trim_trailing(".")
end

Halt.main(System.argv())
