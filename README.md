# Marble Halt

The blog’s marbles and Game of Life pattern slow to a stop on post pages. When their paths or timing change, this command rebuilds the stopping frames.

```sh
elixir halt.exs style.css > halt.css
```

Replace the `slow stop` section of `style.css` with the contents of `halt.css`.

## Files

- [halt.exs](halt.exs)
- [lib/halt/motion.ex](lib/halt/motion.ex)
- [lib/halt/numbers.ex](lib/halt/numbers.ex)
- [lib/halt/stylesheet.ex](lib/halt/stylesheet.ex)
- [README.md](README.md)
