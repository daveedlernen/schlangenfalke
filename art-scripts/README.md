# Art scripts

These Python scripts draw the art for Heimatlos. They were made with Python 3.13, Pillow 13 and NumPy, and you run them from this folder.

These draw the pictures in the game and save them in `2D-simulator/heimatlos/images/`:

| Script | Draws |
|---|---|
| `python3 rooms.py` | the rooms, Heimatlos, the people in the cafeteria, the food and the pictures on the menu cards |
| `python3 export.py` | the store entrance, the door, the customers and what they wear and carry |

The parts of the pictures are in `scenes.py` (furniture and rooms), `foods.py` (food), `accf.py` and `accn.py` (what people wear and carry), and `kit.py` (the sheet that everything is drawn on).

All the other scripts made mockups along the way, like color comparisons. Their pictures go into `mockups/` and `check/`, which aren't in the repo.

`start/` has the pictures that everything started from. Some scripts read them.
