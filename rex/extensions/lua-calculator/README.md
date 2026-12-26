# Lua Calculator

Choose **Lua Calculator** from the Rex command palette or run `rex do lua_calculator` in a Rex terminal. The action opens a floating terminal with your normal Neovim configuration. Calculator mappings are local to the scratch and output buffers.

Type `i` to insert text. The scratchpad runs after a 150 ms pause. Each run starts fresh: use locals above the final expression, `print` for intermediate values, or an explicit `return` for ambiguous Lua syntax.

```lua
local price = 120
local discount = 0.25
price * (1 - discount)
```

The result is `90`. Math names such as `sqrt` and `pi` also work without `math.`.

- **Enter** in normal mode runs the buffer; in visual mode it runs only the selection, without surrounding variables.
- **Space y** copies the output. **Space c** clears the scratchpad.
- **Ctrl-w j/k** switches between the editor and output for scrolling.
- **q** closes the calculator. Edited input is saved to `stdpath('state')/rex-calculator/scratch.lua` and runs again on open. All instances share this file.

Only use trusted input. Runs use a restricted Lua environment in a separate Neovim process with a one-second timeout, not an OS sandbox or a memory limit.

From the dotfiles root, test the evaluator or launch the UI directly:

```sh
nvim --headless -u NONE -l rex/extensions/lua-calculator/evaluator_test.lua
nvim -c "luafile rex/extensions/lua-calculator/nvim.lua"
```
