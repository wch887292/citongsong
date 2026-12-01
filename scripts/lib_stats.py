import json
import collections
import os

BASE = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
tracks = json.load(open(os.path.join(BASE, 'app/src/main/assets/demo/tracks.json'), encoding='utf-8'))
c = collections.Counter(t['type'] for t in tracks)
print('总数:', len(tracks), dict(c))
ny = [t for t in tracks if t['type'].startswith('nanyin')]
print('南音小计:', len(ny), dict(collections.Counter(t['type'] for t in ny)))
mn = [t for t in tracks if not t['type'].startswith('nanyin')]
print('闽南语小计:', len(mn))
print('带歌词曲目:', [t['titleZh'] for t in tracks if t['lyrics']])
sample = [t['titleZh'] for t in tracks if not t['titleZh'].startswith(('【', '南音大谱', '闽南语创作新曲', '戏曲选段·', '闽南童谣·'))]
print('真实曲名样例:', sample[:14])
total_mb = 0
d = os.path.join(BASE, 'app/src/main/assets/audio')
print('音频文件数:', len(os.listdir(d)), '大小MB:', round(sum(os.path.getsize(os.path.join(d, f)) for f in os.listdir(d)) / 1048576, 1))