# -*- coding: utf-8 -*-
"""
三轨歌词创作脚本（2026-11-30）：
为 4 首公共领域传统曲目补齐「闽南语汉字 + 台罗拼音 + 普通话释义」三轨歌词，
与《天乌乌》《丢丢铜仔》同一数据格式（无调号台罗、均分时间轴、总时长=音频时长）。

曲目与文本依据：
- 直入花园（南音散曲）：首两句为传统传唱文本，后两句为演示样例续写；
- 望明月（南音散曲）：依传统曲牌意象创作的演示样例文本；
- 火金姑 / 月光光：闽南传统童谣公共领域传唱文本（版本或有地域差异）。

所有文本均为演示样例，正式发布前须南音专业顾问审校（TDD 6.5 R2）。
"""
import json

PATH = 'app/src/main/assets/demo/tracks.json'

LYRICS_UPDATE = {
    23: {  # 直入花园 nanyin_qu 17000ms
        'description': '南音散曲，首两句为传统传唱文本，后两句为演示样例续写；演示音源为程序合成，正式发布前须南音专业顾问审校。',
        'lyrics': [
            {'startMs': 0, 'endMs': 4250, 'hanzi': '直入花园是花味香', 'pinyin': 'tit-jip hue-hng si hue-bi hiunn', 'mandarin': '走进花园，花儿香气扑鼻'},
            {'startMs': 4250, 'endMs': 8500, 'hanzi': '直入酒店都面带红', 'pinyin': 'tit-jip tsu-tiam to bin-tai ang', 'mandarin': '走进酒家，脸庞都泛红光'},
            {'startMs': 8500, 'endMs': 12750, 'hanzi': '园内蝴蝶采花丛', 'pinyin': 'hng-lai ia-hoe tshai hue-thang', 'mandarin': '园里蝴蝶在花丛间飞舞'},
            {'startMs': 12750, 'endMs': 17000, 'hanzi': '共君来去游花园', 'pinyin': 'kang-kun lai-khi iu hue-hng', 'mandarin': '与君同游这座花园'},
        ],
    },
    24: {  # 望明月 nanyin_qu 16000ms
        'description': '南音散曲，本段为依传统曲牌意象创作的演示样例文本；演示音源为程序合成，正式发布前须南音专业顾问审校。',
        'lyrics': [
            {'startMs': 0, 'endMs': 4000, 'hanzi': '望明月，月照楼台', 'pinyin': 'bong bing-gueh, gueh-tsio lau-tai', 'mandarin': '仰望明月，月光洒在楼台'},
            {'startMs': 4000, 'endMs': 8000, 'hanzi': '思君悠悠心内愁', 'pinyin': 'su-kun iu-iu sim-lai tshiu', 'mandarin': '思念远人，心中愁绪绵绵'},
            {'startMs': 8000, 'endMs': 12000, 'hanzi': '阮心内思君到天光', 'pinyin': 'un sim-lai su-kun kau thinn-kng', 'mandarin': '我心里思念他直到天亮'},
            {'startMs': 12000, 'endMs': 16000, 'hanzi': '月落西山情未休', 'pinyin': 'gueh loh sai-suann tsing be-hiu', 'mandarin': '月落西山，情意仍无尽'},
        ],
    },
    188: {  # 火金姑 folk 11237ms
        'description': '闽南传统童谣（公共领域传唱文本，版本或有地域差异）；演示音源为程序合成。',
        'lyrics': [
            {'startMs': 0, 'endMs': 2809, 'hanzi': '火金姑，十五暝', 'pinyin': 'hue-kim-koo, tsap-goo-me', 'mandarin': '萤火虫，十五夜'},
            {'startMs': 2809, 'endMs': 5618, 'hanzi': '请阿姐，来吃茶', 'pinyin': 'tshiann a-tsi, lai tsiah-te', 'mandarin': '请阿姐来喝茶'},
            {'startMs': 5618, 'endMs': 8427, 'hanzi': '吃茶配米芳', 'pinyin': 'tsiah-te phue bi-hong', 'mandarin': '喝茶配着米香'},
            {'startMs': 8427, 'endMs': 11237, 'hanzi': '火金姑，照路头', 'pinyin': 'hue-kim-koo, tsio-loo-thau', 'mandarin': '萤火虫，照亮路途'},
        ],
    },
    189: {  # 月光光 folk 11637ms
        'description': '闽南传统童谣（公共领域传唱文本，版本或有地域差异）；演示音源为程序合成。',
        'lyrics': [
            {'startMs': 0, 'endMs': 2909, 'hanzi': '月光光，秀才郎', 'pinyin': 'gueh-kng-kng, siu-tsai-long', 'mandarin': '月光亮堂堂，秀才郎'},
            {'startMs': 2909, 'endMs': 5818, 'hanzi': '骑白马，过南塘', 'pinyin': 'khia beh-be, kue lam-thng', 'mandarin': '骑着白马，走过南塘'},
            {'startMs': 5818, 'endMs': 8727, 'hanzi': '南塘水深深', 'pinyin': 'lam-thng tsui tshim-tsim', 'mandarin': '南塘的溪水深深'},
            {'startMs': 8727, 'endMs': 11637, 'hanzi': '阿兄撑船去唐山', 'pinyin': 'a-hiann thin-tsun khi Thng-suann', 'mandarin': '阿兄撑船渡海远行'},
        ],
    },
}

with open(PATH, encoding='utf-8') as f:
    tracks = json.load(f)

changed = 0
for t in tracks:
    upd = LYRICS_UPDATE.get(t['id'])
    if upd:
        t['description'] = upd['description']
        t['lyrics'] = upd['lyrics']
        changed += 1

assert changed == len(LYRICS_UPDATE), f'仅更新 {changed} 首，预期 {len(LYRICS_UPDATE)} 首'

with open(PATH, 'w', encoding='utf-8') as f:
    json.dump(tracks, f, ensure_ascii=False, indent=2)

# 校验：时间轴闭合且不超过音频时长（1200ms 容差内与音频对齐由 smoke_check 负责）
for tid, upd in LYRICS_UPDATE.items():
    end = upd['lyrics'][-1]['endMs']
    dur = next(t['durationMs'] for t in tracks if t['id'] == tid)
    print(f"id={tid} 歌词终值={end}ms 音频时长={dur}ms 差={dur - end}ms")

print(f'已为 {changed} 首曲目写入三轨歌词')