"""Build review sheets from unaltered playthrough captures. Keep reference photographs under private/life."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageOps
import argparse

ROOT = Path(__file__).resolve().parents[2]
FONT = '/System/Library/Fonts/Supplemental/Arial.ttf'

def sheet(destination, items, columns, thumb_width=520):
    height = round(thumb_width*9/16)
    try:
        font = ImageFont.truetype(FONT, 20)
    except OSError:
        font = ImageFont.load_default()
    gutter = 8
    rows = (len(items)+columns-1)//columns
    canvas = Image.new('RGB', (columns*(thumb_width+gutter)+gutter, rows*(height+41)+gutter), '#192127')
    draw = ImageDraw.Draw(canvas)
    for i, (path, label) in enumerate(items):
        with Image.open(path) as opened:
            image = ImageOps.contain(ImageOps.exif_transpose(opened).convert('RGB'), (thumb_width,height))
        x = gutter+(i%columns)*(thumb_width+gutter)
        y = gutter+(i//columns)*(height+41)
        canvas.paste(image, (x+(thumb_width-image.width)//2,y+(height-image.height)//2))
        draw.text((x+2,y+height+5),label,fill='white',font=font)
    destination.parent.mkdir(parents=True,exist_ok=True)
    canvas.save(destination, quality=86, optimize=True)

if __name__ == '__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('captures', type=Path, nargs='?', default=ROOT/'shots/life')
    args=parser.parse_args()
    shots=args.captures
    groups={
        'browns-game-day': [ ('muni-lot-tailgate','Municipal Lot before kickoff'),('browns-arrival','Walking to the stadium'),
            ('browns-gate-refused','Gate before buying a ticket'),('browns-ticket-issued','Ticket and section issued'),
            ('browns-concourse','Inside the concourse'),('browns-bowl','Kickoff simulation')],
        'gateway-games':[('guardians-arrival','Progressive Field from the street'),('guardians-bowl','Baseball simulation'),
            ('rocket-concourse','Rocket Arena concourse'),('rocket-bowl','Basketball simulation'),
            ('rocket-arrival','Huron Road on game day'),('monsters-bowl','Hockey simulation')],
        'downtown-week':[('rockhall-atrium','Rock Hall atrium'),('museum/gallery-detail.png','Museum gallery · instrument display'),
            ('bank-lobby','Public Square bank'),('east-fourth-lunch','East Fourth at lunch'),
            ('public-square-evening','Public Square after sunset')],
    }
    for name, group in groups.items():
        sheet(ROOT/'docs/life/screens'/f'{name}.jpg',[(shots/(photo if Path(photo).suffix else photo+'.jpg'),caption) for photo,caption in group],2)
    real = ROOT/'private/life/photos/browns.jpg'
    if real.exists():
        sheet(shots/'comparisons/stadium.jpg',[(shots/'browns-arrival.jpg','Simulator · southeast approach'),
            (real,'Stadium exterior · 2016 reference')],2)
