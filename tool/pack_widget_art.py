"""Pack Flutter-rendered reward frames into one-shot Android resources."""
from pathlib import Path
from PIL import Image

root = Path(__file__).resolve().parents[1]
res = root / 'android/app/src/main/res'
(res / 'raw').mkdir(exist_ok=True)
for folder in sorted((root / 'build/widget_frames').iterdir()):
    frames = [Image.open(p).convert('RGB') for p in sorted(folder.glob('*.png'))]
    duration = 3200 if folder.name.endswith('_milestone') else 2300
    times = [round(duration * i / (len(frames) - 1) / 10) * 10 for i in range(len(frames))]
    frames[0].save(res / 'raw' / f'reveal_{folder.name}.gif', save_all=True,
                   append_images=frames[1:], duration=[b-a for a,b in zip(times,times[1:])] + [100],
                   disposal=1)
