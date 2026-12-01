import { util } from '@kit.ArkTS';
import { common } from '@kit.AbilityKit';
import { Track, LyricLine } from '../model/TrackModels';

/**
 * 曲目数据仓库：读取 rawfile/tracks.json，解析为 Track 数组并做进程内缓存。
 * - 缓存命中直接返回；
 * - 并发加载通过共享 Promise 去重；
 * - 加载失败清空共享 Promise 以允许重试。
 */
export class TrackRepository {
  private static tracks: Track[] = [];
  private static loadPromise: Promise<Track[]> | null = null;

  static async loadTracks(context: common.Context): Promise<Track[]> {
    if (TrackRepository.tracks.length > 0) {
      return TrackRepository.tracks;
    }
    if (TrackRepository.loadPromise === null) {
      TrackRepository.loadPromise = TrackRepository.doLoad(context).catch((err: Error) => {
        TrackRepository.loadPromise = null;
        throw err;
      });
    }
    return TrackRepository.loadPromise;
  }

  static getTrackById(id: string): Track | null {
    for (const t of TrackRepository.tracks) {
      if (t.id === id) {
        return t;
      }
    }
    return null;
  }

  static isLoaded(): boolean {
    return TrackRepository.tracks.length > 0;
  }

  private static async doLoad(context: common.Context): Promise<Track[]> {
    const bytes = await context.resourceManager.getRawFileContent('tracks.json');
    const decoder = util.TextDecoder.create('utf-8');
    const text = decoder.decodeToString(bytes);
    return TrackRepository.parseTracks(text);
  }

  private static parseTracks(text: string): Track[] {
    const root: ESObject = JSON.parse(text);
    const rawArr: ESObject[] = root as ESObject[];
    const out: Track[] = [];
    for (const item of rawArr) {
      out.push(TrackRepository.parseTrack(item));
    }
    TrackRepository.tracks = out;
    return out;
  }

  private static parseTrack(obj: ESObject): Track {
    const lyrics: LyricLine[] = [];
    const rawLyrics: ESObject[] = obj.lyrics as ESObject[];
    if (rawLyrics !== undefined && rawLyrics !== null) {
      for (const l of rawLyrics) {
        const line: LyricLine = {
          startMs: Number(l.startMs ?? 0),
          endMs: Number(l.endMs ?? 0),
          hanzi: String(l.hanzi ?? ''),
          pinyin: String(l.pinyin ?? ''),
          mandarin: String(l.mandarin ?? '')
        };
        lyrics.push(line);
      }
    }
    const t: Track = {
      id: String(obj.id ?? ''),
      titleZh: String(obj.titleZh ?? ''),
      titleMandarin: String(obj.titleMandarin ?? ''),
      titlePinyin: String(obj.titlePinyin ?? ''),
      type: String(obj.type ?? ''),
      artist: String(obj.artist ?? ''),
      album: String(obj.album ?? ''),
      dialect: String(obj.dialect ?? ''),
      region: String(obj.region ?? ''),
      // 归一化音频路径：数据源沿用 Android 端的 asset:///audio/ 协议地址，
      // 鸿蒙 rawfile 实际目录是 rawfile/audio/<文件名>，这里统一去掉协议前缀只留文件名。
      audioPath: TrackRepository.normalizeAudioPath(String(obj.audioPath ?? '')),
      durationMs: Number(obj.durationMs ?? 0),
      guanmen: String(obj.guanmen ?? ''),
      gunmen: String(obj.gunmen ?? ''),
      liaopai: String(obj.liaopai ?? ''),
      description: String(obj.description ?? ''),
      lyrics: lyrics
    };
    return t;
  }

  private static normalizeAudioPath(raw: string): string {
    let path = raw;
    const assetPrefix = 'asset:///audio/';
    if (path.startsWith(assetPrefix)) {
      path = path.substring(assetPrefix.length);
    }
    // 兜底：万一上游出现目录前缀混合的情况，只保留最后一个路径段
    const slash = path.lastIndexOf('/');
    if (slash >= 0) {
      path = path.substring(slash + 1);
    }
    return path;
  }
}