# The ROG Strix G16 G615LR's NumberPad: upstream's g635 keys, with the grid and the on/off corner
# measured from the printed pad (touchpad units, 4762 x 3099, 32 a mm). g635's grid sat up to 4 mm
# above and left of the printed keys, so a touch low on a key could give the key below, and its
# top-right corner (the last 19 x 9 mm) caught only the right half of the NUMLK print, which is
# centred about 18 mm in from the right edge and 8 mm down.
from layouts.g635 import *  # pyright: ignore[reportMissingImports]

# The printed grid: five columns of equal width, four rows; Backspace and Enter span two rows each
top_offset = 484
bottom_offset = 199
left_offset = 188
right_offset = 52

# NUMLK with a margin all round, down to just above the keys
top_right_icon_width = 1100
top_right_icon_height = 450
