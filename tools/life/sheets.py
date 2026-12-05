"""Build review sheets from unaltered playthrough captures. Keep reference photographs under private/life."""
import argparse
import json
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageOps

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

def chrome_images(directories):
    """Resolve each view to its first passing take, even if an earlier take left JPEGs."""
    views, images = set(), {}
    package = None
    for folder in directories:
        run = json.loads((folder/'chrome.json').read_text())
        if not run.get('pckSha256') or (package is not None and package != run['pckSha256']):
            raise ValueError(f'Chrome exports differ at {folder}')
        package = run['pckSha256']
        for row in run['views']:
            if row['name'] in views or row.get('error') or row['errors']:
                continue
            views.add(row['name'])
            for shot in row['shots']:
                name = shot['name']
                if Path(name).name != name or name in images:
                    raise ValueError(f'Invalid or repeated shot {name}')
                images[name] = folder/(name+'.jpg')
    return images


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('captures', type=Path, nargs='?', default=ROOT/'shots/life')
    parser.add_argument('--chrome', action='append', type=Path, help='Chrome run directory, repeat in attempt order')
    parser.add_argument('--offices', type=Path, help='native box-office tour PNG directory')
    parser.add_argument('--holiday', type=Path, help='matched native and Chrome holiday review directory')
    parser.add_argument('--output-dir', type=Path, default=ROOT/'docs/life/screens')
    parser.add_argument('--only', nargs='+', help='build only the named sheet(s)')
    args = parser.parse_args()
    shots = args.captures
    offices = args.offices or shots/'box-offices-2026-12-05'
    holiday = args.holiday or shots/'review'
    measured = chrome_images(args.chrome) if args.chrome else None

    def chrome(name):
        if measured is None:
            return shots/(name+'.jpg')
        if name not in measured:
            raise ValueError(f'Missing {name} in passing Chrome views')
        return measured[name]

    # Resolve filenames only for requested sheets. The native office tour has a
    # dedicated usher checkpoint before entering the section and a first-person seat view.
    groups = {
        'browns-game-day': [
            ('muni-lot-tailgate','Municipal Lot before kickoff'), ('browns-arrival','Approach to Huntington Bank Field'),
            ('browns-gate-refused','The gate requires a ticket'), ('browns-staffed-line','Join the ticket line'),
            ('browns-ticket-window','The agent calls the next guest'), ('browns-ticket-issued','Ticket issued for the selected section'),
            ('browns-bag-check','Bag tray at the entry check'), ('browns-gate-wallet','Present the saved ticket at the scanner'),
            ('browns-concourse','Inside after the gate scan'), ('browns-bowl','The game from the purchased section')],
        'gate-to-seat': [
            (offices/'browns-gate.png','Gate before purchase'), (offices/'browns-line.png','Join the moving line'),
            (offices/'browns-window.png','Reach the ticket agent'), (offices/'browns-issued.png','Receive the ticket'),
            (offices/'browns-scan.png','Show the pass at the scanner'), (offices/'browns-concourse.png','Enter the concourse'),
            (offices/'browns-usher.png','Present the section to the usher'), (offices/'browns-seat.png','View from the assigned seat')],
        'gateway-games': [
            ('guardians-arrival','Progressive Field from the street'), ('guardians-bowl','Baseball from the seat'),
            ('rocket-arrival','Huron Road on game day'), ('rocket-concourse','Rocket Arena concourse'),
            ('rocket-bowl','Basketball from the seat'), ('monsters-bowl','Hockey from the seat')],
        'downtown-week': [
            ('rockhall-atrium','Rock Hall public atrium'), ('rockhall-gallery','Inside the ticketed gallery'),
            ('bank-lobby','Public Square bank'), ('east-fourth-lunch','East Fourth at lunch'),
            ('public-square-evening','Public Square in the evening'), (holiday/'holiday-web-tree.png','Dec 6 · Public Square tree in Chrome')],
        'rockhall-admission': [
            ('rockhall-atrium','Arrive at the public atrium'), ('rockhall-conversation','Talk to the admissions attendant'),
            ('rockhall-receipt','Receive the museum ticket'), ('rockhall-scanner','Present the gallery ticket'),
            ('rockhall-gallery','Walk into the gallery')],
        'public-square-holiday': [
            (holiday/'holiday-native-tree.png','Lit tree · native Godot'), (holiday/'holiday-web-tree.png','Lit tree · Chrome'),
            (holiday/'holiday-native-rink.png','Operating rink · native Godot'), (holiday/'holiday-web-rink.png','Operating rink · Chrome')],
    }
    chosen = args.only or list(groups)
    if set(chosen) - groups.keys():
        parser.error('unknown sheet. Available: ' + ', '.join(groups))
    try:
        items = {key: [(p if isinstance(p, Path) else chrome(p), label) for p, label in groups[key]] for key in chosen}
        for rows in items.values():
            for path, _ in rows:
                if not path.is_file():
                    raise ValueError(f'Missing source screenshot {path}')
        for key, rows in items.items():
            sheet(args.output_dir/(key+'.jpg'), rows, 2)
        real = ROOT/'private/life/photos/browns.jpg'
        if not args.only and real.exists():
            sheet(shots/'comparisons/stadium.jpg',[(chrome('browns-arrival'),'Simulator · southeast approach'),
                (real,'Stadium exterior · 2016 reference')],2)
    except (ValueError, OSError) as exc:
        parser.exit(1, str(exc)+'\n')


if __name__ == '__main__':
    main()
