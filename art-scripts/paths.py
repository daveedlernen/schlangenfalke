# Where everything is. Mockups and the small pictures for checking go into mockups/ and
# check/, which aren't in the repo.
import os
from PIL import ImageFont
HERE=os.path.dirname(os.path.abspath(__file__))+'/'
GAME=os.path.dirname(HERE[:-1])+'/2D-simulator/heimatlos/'
FONTS=GAME+'../shared/fonts/'
START,MOCKUPS,CHECK=HERE+'start/',HERE+'mockups/',HERE+'check/'
for d in(MOCKUPS,CHECK):os.makedirs(d,exist_ok=True)
def tag_font(size):   # the letters on the price tags
    f=ImageFont.truetype(FONTS+'Inter.woff2',size);f.set_variation_by_name('Bold');return f
