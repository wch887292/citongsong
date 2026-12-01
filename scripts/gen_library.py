import json
import os
import random
import shutil
import subprocess
import wave

import numpy as np

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
ASSETS = os.path.join(ROOT, "app", "src", "main", "assets")
AUDIO_DIR = os.path.join(ASSETS, "audio")
TMP_DIR = os.path.join(ROOT, "scripts", "_tmp_wav")

SR = 16000
SCALE_LOW = [220.00, 246.94, 277.18, 329.63, 369.99, 440.00, 493.88, 554.37, 659.25, 739.99]
SCALE_HIGH = [440.00, 493.88, 554.37, 659.25, 739.99, 880.00, 987.77, 1108.73, 1318.51, 1479.98]

GUANMEN = ["五空管", "四空管", "五空四仪管", "倍思管"]

ZHI_NAMES = ["自来生长", "一纸相思", "趁赏花灯", "出庭前", "为君出", "轻步行"]
PU_FAMOUS = ["四时景", "梅花操", "八骏马", "百鸟归巢"]
GUNMEN_LIST = [
    "中滚", "短滚", "长滚", "寡北", "北相思", "二调", "相思引", "水车歌",
    "双闺", "皂罗袍", "福马郎", "望吾乡", "满堂红", "一江风", "锦板",
    "越恁好", "四边静", "麻婆子", "红衫儿", "生查子"
]
QU_REAL = ["直入花园", "望明月"]

POP_REAL = [
    "爱拼才会赢", "世界第一等", "浪子回头", "欢喜就好", "家后", "向前行",
    "爱情的骗子我问你", "金包银", "爱情恰恰", "舞女", "车站", "浪子的心情",
    "心肝宝贝", "一支小雨伞", "爱情限时批", "树枝孤鸟", "心爱的人",
    "人生的歌", "男儿的心声", "胜负", "心内话"
]
OLDIE_REAL = [
    "雨夜花", "望春风", "四季红", "月夜愁", "河边春梦", "白牡丹",
    "可怜恋花再会吧", "港边惜别", "黄昏再会", "快乐出帆", "心酸酸",
    "菅芒花", "雨中鸟", "港都夜雨", "安平追想曲", "淡水暮色",
    "思慕的人", "旧情绵绵", "望你早归", "南都之夜", "卖肉粽"
]
OPERA_REAL = [
    "陈三五娘", "山伯英台", "吕蒙正", "什细记", "雪梅思君",
    "梁山伯与祝英台", "白蛇传", "孟丽君"
]
FOLK_REAL = [
    "天乌乌", "丢丢铜仔", "火金姑", "月光光", "点仔胶",
    "秀才骑马弄弄来", "一只鸟仔哮啾啾", "六月茉莉", "农村曲"
]

LYRICS_TIWUWU = [
    {"startMs": 0, "endMs": 7500, "hanzi": "天乌乌，欲落雨", "pinyin": "thinn-oo-oo, beh-loh-hoo", "mandarin": "天黑黑，要下雨了"},
    {"startMs": 7500, "endMs": 15500, "hanzi": "阿公仔夯锄头，欲掘芋", "pinyin": "a-kong-a gia ti-thau, beh-khut-oo", "mandarin": "爷爷扛着锄头，要去挖芋头"},
    {"startMs": 15500, "endMs": 22500, "hanzi": "掘啊掘，掘啊掘", "pinyin": "khut-ah-khut, khut-ah-khut", "mandarin": "挖啊挖，挖啊挖"},
    {"startMs": 22500, "endMs": 30000, "hanzi": "掘着一尾旋留鼓", "pinyin": "khut-tioh-tsit-bui suan-liu-koo", "mandarin": "挖到一条泥鳅"},
]
LYRICS_DIUDIUDUN = [
    {"startMs": 0, "endMs": 7000, "hanzi": "火车行到伊都，丢丢铜仔", "pinyin": "hoo-tshia kiann kau i-too, tiu-tiu-thang", "mandarin": "火车开过来，叮叮咚咚"},
    {"startMs": 7000, "endMs": 14000, "hanzi": "磅空山洞内伊都，雨滴落土", "pinyin": "pong-khang suann-tong-lai i-too, hoo-tih-loh-thoo", "mandarin": "穿过山洞，雨滴落尘"},
    {"startMs": 14000, "endMs": 21000, "hanzi": "丢丢铜仔，伊都，丢丢铜仔", "pinyin": "tiu-tiu-thang i-too, tiu-tiu-thang", "mandarin": "叮叮咚咚（水滴拟声）"},
    {"startMs": 21000, "endMs": 28000, "hanzi": "溪水涨涨伊都，流到渡头", "pinyin": "khue-tsui tiunn-tiunn i-too, lau kau too-thau", "mandarin": "溪水涨涨，流到渡口"},
]


def build_tracks():
    tracks = []

    def add(title_zh, title_man, title_py, typ, artist, album, dialect, region,
            seconds, timbre, tempo, scale, guanmen=None, gunmen=None,
            liaopai=None, desc="", lyrics=None):
        tid = len(tracks) + 1
        tracks.append({
            "id": tid,
            "titleZh": title_zh,
            "titleMandarin": title_man,
            "titlePinyin": title_py,
            "type": typ,
            "artist": artist,
            "album": album,
            "dialect": dialect,
            "region": region,
            "audioPath": f"asset:///audio/lib_{tid:03d}.m4a",
            "durationMs": None,
            "guanmen": guanmen,
            "gunmen": gunmen,
            "liaopai": liaopai,
            "description": desc,
            "lyrics": lyrics or [],
            "_seconds": seconds,
            "_timbre": timbre,
            "_tempo": tempo,
            "_scale": scale,
        })

    for i, name in enumerate(ZHI_NAMES):
        n = 2 if i < 4 else 1
        for k in range(n):
            suffix = f"（选段 {k + 1}）" if n > 1 else ""
            add(
                f"指套《{name}》{suffix}".strip(),
                f"南音指套《{name}》结构演示条目",
                "nanyin-zhi-tao",
                "nanyin_zhi", "示范弦社", "南音指套", "泉腔", "泉州",
                random.Random(1000 + i).uniform(15, 19),
                "flute", 0.58, SCALE_LOW,
                guanmen=GUANMEN[i % 4],
                desc="真实指套曲名；演示音源为程序合成，曲词对照版本制作中。",
            )

    for name in PU_FAMOUS:
        add(
            f"《{name}》",
            f"南音大谱《{name}》结构演示条目",
            "nan-yin-ta-pu",
            "nanyin_pu", "示范弦社", "南音四大名谱", "泉腔", "泉州",
            18.0, "flute", 0.62, SCALE_LOW,
            desc="南音大谱名目；器乐曲无唱词，演示音源为程序合成。",
        )
    for k in range(8):
        add(
            f"南音大谱·演示条目 {k + 1:02d}",
            "南音器乐大谱演示条目（谱名待专业审校）",
            "nan-yin-ta-pu",
            "nanyin_pu", "示范弦社", "南音大谱（演示）", "泉腔", "泉州",
            16.0 + k * 0.4, "string", 0.60, SCALE_LOW,
            desc="器乐大谱演示条目；谱名以专业顾问审校为准，演示音源为程序合成。",
        )

    add(
        "直入花园",
        "南音入门散曲《直入花园》结构演示条目",
        "tit-jip-hue-hng",
        "nanyin_qu", "示范弦社", "南音散曲", "泉腔", "泉州",
        17.0, "string", 0.56, SCALE_LOW,
        guanmen="五空管",
        desc="传统南音入门散曲；演示音源为程序合成，曲词对照版本制作中。",
    )
    add(
        "望明月",
        "南音散曲《望明月》结构演示条目",
        "bang-bing-goat",
        "nanyin_qu", "示范弦社", "南音散曲", "泉腔", "泉州",
        16.0, "flute", 0.57, SCALE_LOW,
        guanmen="四空管",
        desc="南音散曲名目；演示音源为程序合成，曲词对照版本制作中。",
    )
    idx = 0
    while idx < 76:
        g = GUNMEN_LIST[idx % len(GUNMEN_LIST)]
        seq = idx // len(GUNMEN_LIST) + 1
        add(
            f"【{g}】演示条目 {seq:02d}",
            f"按真实滚门/曲牌【{g}】组织的演示条目",
            "gun-men-shi-li",
            "nanyin_qu", "示范弦社", "南音散曲（演示）", "泉腔", "泉州",
            14.0 + random.Random(2000 + idx).uniform(0, 4),
            "string" if idx % 2 == 0 else "flute",
            0.55, SCALE_LOW,
            guanmen=GUANMEN[idx % 4],
            gunmen=g,
            liaopai=["紧叠", "一二拍", "三拍", "七撩拍"][idx % 4],
            desc="按真实滚门/曲牌名目组织的演示条目；音源为程序合成，曲词对照制作中，名目以专业审校为准。",
        )
        idx += 1

    assert len(tracks) == 100, f"nanyin count = {len(tracks)}"

    for name in POP_REAL:
        add(
            name,
            f"闽南语歌曲《{name}》结构演示条目",
            "minnan-gequ",
            "pop", "演示演唱者", "演示曲库", "闽南语", "闽南",
            random.Random(3000 + len(tracks)).uniform(11, 15),
            "pluck", 0.42, SCALE_HIGH,
            desc="歌名用于曲库结构演示；演示音源为程序合成，非原曲，正式版以授权曲库为准。",
        )
    while sum(1 for t in tracks if t["type"] == "pop") < 54:
        n = sum(1 for t in tracks if t["titleZh"].startswith("闽南语创作新曲")) + 1
        add(
            f"闽南语创作新曲·演示位 {n:02d}",
            "为平台规划的闽南语创作新曲预留演示位",
            "chuangzuo-xinqu",
            "pop", "演示音源", "创作新曲（演示）", "闽南语", "闽南",
            random.Random(4000 + n).uniform(11, 15),
            "pluck", 0.44, SCALE_HIGH,
            desc="创作新曲演示位；演示音源为程序合成。",
        )

    for name in OLDIE_REAL:
        add(
            name,
            f"台语经典《{name}》结构演示条目",
            "taiyu-jingdian",
            "oldie", "演示演唱者", "台语经典（结构演示）", "闽南语", "闽南",
            random.Random(5000 + len(tracks)).uniform(11, 15),
            "pluck", 0.40, SCALE_HIGH,
            desc="经典歌名用于曲库结构演示；演示音源为程序合成，非原曲。",
        )

    for name in OPERA_REAL:
        add(
            f"歌仔戏《{name}》选段",
            f"歌仔戏经典剧目《{name}》结构演示条目",
            "gezaixi-xuanduan",
            "opera", "演示剧团", "戏曲选段（演示）", "闽南语", "闽南",
            random.Random(6000 + len(tracks)).uniform(12, 16),
            "string", 0.50, SCALE_LOW,
            desc="歌仔戏经典剧目名用于结构演示；演示音源为程序合成，非原曲。",
        )
    for k in range(2):
        add(
            f"戏曲选段·演示位 {k + 1:02d}",
            "戏曲选段预留演示位",
            "xiqu-yanwei",
            "opera", "演示音源", "戏曲选段（演示）", "闽南语", "闽南",
            13.0 + k, "string", 0.52, SCALE_LOW,
            desc="戏曲选段演示位；演示音源为程序合成。",
        )

    for k, name in enumerate(FOLK_REAL):
        lyrics = []
        if name == "天乌乌":
            lyrics = LYRICS_TIWUWU
            seconds = 30.0
        elif name == "丢丢铜仔":
            lyrics = LYRICS_DIUDIUDUN
            seconds = 28.0
        else:
            seconds = random.Random(7000 + k).uniform(9, 13)
        add(
            name,
            f"闽南传统歌谣《{name}》",
            "chuantong-geyao",
            "folk", "示范合唱团", "传统歌谣", "闽南语", "闽南",
            seconds, "pluck", 0.34, SCALE_HIGH,
            desc="传统歌谣（公共领域传唱文本，版本或有地域差异）；演示音源为程序合成。"
            if lyrics else
            "传统歌谣名目用于结构演示；演示音源为程序合成，曲词对照制作中。",
            lyrics=lyrics,
        )
    while sum(1 for t in tracks if t["type"] == "folk") < 15:
        n = sum(1 for t in tracks if t["titleZh"].startswith("闽南童谣")) + 1
        add(
            f"闽南童谣·演示位 {n:02d}",
            "闽南童谣演示位",
            "tongyao-yanwei",
            "folk", "示范合唱团", "传统歌谣（演示）", "闽南语", "闽南",
            random.Random(8000 + n).uniform(9, 13),
            "pluck", 0.36, SCALE_HIGH,
            desc="童谣演示位；演示音源为程序合成，曲词对照制作中。",
        )

    assert len(tracks) == 200, f"total count = {len(tracks)}"
    return tracks


def synth(seconds, seed, timbre, tempo, scale):
    rnd = random.Random(seed)
    total = int(SR * seconds)
    buf = np.zeros(total)
    pos = 0
    while pos < total:
        f = scale[rnd.randrange(len(scale))]
        dur = tempo * rnd.uniform(0.8, 1.25)
        vol = rnd.uniform(0.55, 0.85)
        n = min(int(SR * dur), total - pos)
        t = np.arange(n) / SR
        env = np.minimum(1.0, t / 0.02) * np.exp(-2.2 * t / dur)
        s = np.sin(2 * np.pi * f * t) * vol * env
        if timbre == "flute":
            s += (0.35 * np.sin(4 * np.pi * f * t) + 0.12 * np.sin(6 * np.pi * f * t)) * vol * env
        elif timbre == "pluck":
            s += 0.5 * np.sin(6 * np.pi * f * t) * np.exp(-6 * t) * vol * env
        else:
            s += 0.25 * np.sin(4 * np.pi * f * t) * vol * env
        buf[pos:pos + n] += s
        pos += n + int(SR * rnd.uniform(0.02, 0.10))
    peak = max(1e-9, float(np.max(np.abs(buf))))
    return (buf * (0.85 / peak) * 32767).astype(np.int16)


def transcode(wav_path, m4a_path):
    subprocess.run(
        ["ffmpeg", "-y", "-loglevel", "error", "-i", wav_path,
         "-c:a", "aac", "-b:a", "64k", m4a_path],
        check=True,
    )


def probe_ms(m4a_path):
    out = subprocess.run(
        ["ffprobe", "-v", "error", "-show_entries", "format=duration",
         "-of", "csv=p=0", m4a_path],
        capture_output=True, text=True, check=True,
    )
    return int(float(out.stdout.strip()) * 1000)


def main():
    os.makedirs(AUDIO_DIR, exist_ok=True)
    for fn in os.listdir(AUDIO_DIR):
        os.remove(os.path.join(AUDIO_DIR, fn))
    os.makedirs(TMP_DIR, exist_ok=True)

    tracks = build_tracks()
    print(f"meta tracks = {len(tracks)}")

    for i, t in enumerate(tracks, start=1):
        wav_path = os.path.join(TMP_DIR, f"tmp_{i:03d}.wav")
        m4a_path = os.path.join(AUDIO_DIR, f"lib_{i:03d}.m4a")
        frames = synth(t["_seconds"], i * 97, t["_timbre"], t["_tempo"], t["_scale"])
        with wave.open(wav_path, "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(SR)
            w.writeframes(frames.tobytes())
        transcode(wav_path, m4a_path)
        real_ms = probe_ms(m4a_path)
        t["durationMs"] = real_ms
        for lyric in t["lyrics"]:
            if lyric["endMs"] > real_ms:
                lyric["endMs"] = real_ms
        if i % 20 == 0:
            print(f"  done {i}/200")

    shutil.rmtree(TMP_DIR, ignore_errors=True)

    for t in tracks:
        for k in ("_seconds", "_timbre", "_tempo", "_scale"):
            t.pop(k)

    with open(os.path.join(ASSETS, "demo", "tracks.json"), "w", encoding="utf-8") as f:
        json.dump(tracks, f, ensure_ascii=False, indent=2)

    def tid_of(prefix):
        return next(t["id"] for t in tracks if t["titleZh"].startswith(prefix))

    instruments = [
        {"id": 1, "name": "琵琶", "groupName": "上四管",
         "intro": "横抱曲项琵琶，南音乐队之核心，弹奏姿势与技法保存古制，与敦煌壁画中的乐器形制一脉相承。",
         "demoTrackId": tid_of("《梅花操》")},
        {"id": 2, "name": "洞箫", "groupName": "上四管",
         "intro": "又称南管箫，取竹制十目九节之形，音色苍润低回，与琵琶互为骨干。",
         "demoTrackId": tid_of("直入花园")},
        {"id": 3, "name": "二弦", "groupName": "上四管",
         "intro": "弓弦乐器，音色细腻，随洞箫而行，宜虚宜实，是弦管合乐中的润饰声部。",
         "demoTrackId": tid_of("《梅花操》")},
        {"id": 4, "name": "三弦", "groupName": "上四管",
         "intro": "弹拨乐器，音低而浑厚，与琵琶一低一高相对成和，托底稳固。",
         "demoTrackId": tid_of("直入花园")},
        {"id": 5, "name": "拍板", "groupName": "上四管",
         "intro": "五片荔枝木制板，演唱者手持而击，所谓执节者歌，掌全曲之节。",
         "demoTrackId": tid_of("指套《一纸相思》")},
        {"id": 6, "name": "四宝", "groupName": "下四管",
         "intro": "四片竹板双手碰击，声清脆有律，常用于热闹场合，为下四管之首。",
         "demoTrackId": tid_of("天乌乌")},
    ]
    with open(os.path.join(ASSETS, "demo", "instruments.json"), "w", encoding="utf-8") as f:
        json.dump(instruments, f, ensure_ascii=False, indent=2)

    sizes = {}
    for fn in os.listdir(AUDIO_DIR):
        sizes[fn] = os.path.getsize(os.path.join(AUDIO_DIR, fn))
    total_mb = sum(sizes.values()) / 1024 / 1024
    print(f"audio files = {len(sizes)}, total = {total_mb:.1f} MB")
    print("GEN LIBRARY DONE")


if __name__ == "__main__":
    main()