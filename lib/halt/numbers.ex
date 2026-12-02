defmodule Halt.Numbers do
  def round_to(x, 0), do: if(negative?(x), do: -scaled(x, 0), else: scaled(x, 0))

  def round_to(x, digits) do
    q = scaled(x, digits) / Integer.pow(10, digits)
    if negative?(x), do: -q, else: q
  end

  def fixed(x, digits) do
    q = scaled(x, digits)
    p = Integer.pow(10, digits)
    fraction = q |> rem(p) |> Integer.to_string() |> String.pad_leading(digits, "0")
    if(negative?(x), do: "-", else: "") <> "#{div(q, p)}.#{fraction}"
  end

  # The Python version rounded halfway cases to even. Keep the CSS numbers consistent.
  defp scaled(x, digits) do
    {num, den} = Float.ratio(abs(x))
    whole = num * Integer.pow(10, digits)
    q = div(whole, den)
    r = rem(whole, den)
    if 2 * r > den or (2 * r == den and rem(q, 2) == 1), do: q + 1, else: q
  end

  # The formatter needs the sign of -0.0 too.
  defp negative?(x) do
    <<sign::1, _::bitstring>> = <<x::float>>
    sign == 1
  end
end
