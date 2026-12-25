# Art sources
Every figure, weapon and jewel is made by these Python scripts; nothing here goes into the APK.

1. `gen_tex.py` paints the material sheets, `sets.py` and `foes.py` build the bodies on the CC0 base mesh of MakeHuman, `items.py` the weapons, shields, rings and necklaces.
2. `opt.py` welds each figure into four materials, removes hidden faces and makes four levels of detail. `strips.py` stacks the texture sheets.
3. `godot --headless --script res://tools/bake_fig.gd -- <folder with the results>` writes `assets/fig`.

The scripts expect the MakeHuman data (CC0) beside them; see the paths at the top of `human.py`.
