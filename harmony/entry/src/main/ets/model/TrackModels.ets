/**
 * 曲目数据模型：与 rawfile/tracks.json 字段一一对应。
 */

export interface LyricLine {
  startMs: number;
  endMs: number;
  hanzi: string;
  pinyin: string;
  mandarin: string;
}

export interface Track {
  id: string;
  titleZh: string;        // 曲名（闽南语汉字书写）
  titleMandarin: string;  // 曲名普通话释义
  titlePinyin: string;    // 曲名闽南语拼音
  type: string;           // 门类：南音·指 / 南音·谱 / 南音·曲 / 闽南语流行 / 闽南语老歌 / 戏曲选段 / 歌谣童谣
  artist: string;
  album: string;
  dialect: string;
  region: string;
  audioPath: string;      // 如 "lib_001.m4a"，实际读取 rawfile/audio/<audioPath>
  durationMs: number;
  guanmen: string;        // 管门（南音调式）
  gunmen: string;         // 滚门（南音曲牌门类）
  liaopai: string;        // 撩拍（南音节拍）
  description: string;
  lyrics: LyricLine[];
}

export function makeEmptyTrack(): Track {
  const emptyLyrics: LyricLine[] = [];
  return {
    id: '',
    titleZh: '',
    titleMandarin: '',
    titlePinyin: '',
    type: '',
    artist: '',
    album: '',
    dialect: '',
    region: '',
    audioPath: '',
    durationMs: 0,
    guanmen: '',
    gunmen: '',
    liaopai: '',
    description: '',
    lyrics: emptyLyrics
  };
}