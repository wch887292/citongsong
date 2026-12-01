import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';

const PREF_FILE: string = 'citong_user_data';
const KEY_FAV: string = 'favorite_ids';
const KEY_HISTORY: string = 'play_history';
const KEY_ELDER: string = 'elder_mode';
const KEY_PINYIN: string = 'show_pinyin';
const KEY_MANDARIN: string = 'show_mandarin';
const KEY_SPEED_IDX: string = 'speed_idx';
const HISTORY_MAX: number = 50;

/**
 * 用户数据存储：收藏 id 集合、播放历史与长辈模式/歌词对照开关。
 * - AppStorage（键 favoriteIds / historyIds / elderMode / showPinyin / showMandarin）承担 UI 即时刷新；
 * - Preferences 承担持久化（应用重启后恢复）。
 */
export class UserDataStore {
  private static pref: preferences.Preferences | null = null;

  static async init(context: common.Context): Promise<void> {
    if (UserDataStore.pref !== null) {
      return;
    }
    try {
      const p = await preferences.getPreferencesAsync(context, PREF_FILE);
      UserDataStore.pref = p;
      const favText = await p.get(KEY_FAV, '[]') as string;
      const hisText = await p.get(KEY_HISTORY, '[]') as string;
      const elder = await p.get(KEY_ELDER, false) as boolean;
      const pinyin = await p.get(KEY_PINYIN, true) as boolean;
      const mandarin = await p.get(KEY_MANDARIN, true) as boolean;
      const speedIdx = await p.get(KEY_SPEED_IDX, 2) as number;
      AppStorage.setOrCreate('favoriteIds', UserDataStore.parseIds(favText));
      AppStorage.setOrCreate('historyIds', UserDataStore.parseIds(hisText));
      AppStorage.setOrCreate('elderMode', elder);
      AppStorage.setOrCreate('showPinyin', pinyin);
      AppStorage.setOrCreate('showMandarin', mandarin);
      AppStorage.setOrCreate('speedIdx', speedIdx);
    } catch (err) {
      console.info('UserDataStore init failed: ' + String(err));
      AppStorage.setOrCreate('favoriteIds', [] as string[]);
      AppStorage.setOrCreate('historyIds', [] as string[]);
      AppStorage.setOrCreate('elderMode', false);
      AppStorage.setOrCreate('showPinyin', true);
      AppStorage.setOrCreate('showMandarin', true);
      AppStorage.setOrCreate('speedIdx', 2);
    }
  }

  /** P2：倍速档位持久化（SPEED_VALUES 下标 0-5）。 */
  static async setSpeedIdx(idx: number): Promise<void> {
    try {
      AppStorage.setOrCreate('speedIdx', idx);
      const p = UserDataStore.pref;
      if (p !== null) {
        await p.put(KEY_SPEED_IDX, idx);
        await p.flush();
      }
    } catch (err) {
      console.info('setSpeedIdx failed: ' + String(err));
    }
  }

  /** P1-H4：设置长辈模式——先写 AppStorage 驱动 UI，再持久化。 */
  static async setElderMode(value: boolean): Promise<void> {    try {
      AppStorage.setOrCreate('elderMode', value);
      const p = UserDataStore.pref;
      if (p !== null) {
        await p.put(KEY_ELDER, value);
        await p.flush();
      }
    } catch (err) {
      console.info('setElderMode failed: ' + String(err));
    }
  }

  /** P1-H5：歌词拼音行/释义行开关，与长辈模式同一模式（AppStorage + Preferences）。 */
  static async setShowPinyin(value: boolean): Promise<void> {
    try {
      AppStorage.setOrCreate('showPinyin', value);
      const p = UserDataStore.pref;
      if (p !== null) {
        await p.put(KEY_PINYIN, value);
        await p.flush();
      }
    } catch (err) {
      console.info('setShowPinyin failed: ' + String(err));
    }
  }

  static async setShowMandarin(value: boolean): Promise<void> {
    try {
      AppStorage.setOrCreate('showMandarin', value);
      const p = UserDataStore.pref;
      if (p !== null) {
        await p.put(KEY_MANDARIN, value);
        await p.flush();
      }
    } catch (err) {
      console.info('setShowMandarin failed: ' + String(err));
    }
  }

  static isFavorite(id: string): boolean {
    const ids: string[] = AppStorage.get<string[]>('favoriteIds') ?? [];
    return ids.includes(id);
  }

  static async toggleFavorite(id: string): Promise<void> {
    try {
      const cur: string[] = AppStorage.get<string[]>('favoriteIds') ?? [];
      let next: string[];
      if (cur.includes(id)) {
        next = cur.filter((x: string) => x !== id);
      } else {
        next = cur.slice();
        next.unshift(id);
      }
      AppStorage.setOrCreate('favoriteIds', next);
      await UserDataStore.persist(KEY_FAV, next);
    } catch (err) {
      console.info('toggleFavorite failed: ' + String(err));
    }
  }

  static async pushHistory(id: string): Promise<void> {
    try {
      const cur: string[] = AppStorage.get<string[]>('historyIds') ?? [];
      const next: string[] = cur.filter((x: string) => x !== id);
      next.unshift(id);
      if (next.length > HISTORY_MAX) {
        const trimmed = next.slice(0, HISTORY_MAX);
        AppStorage.setOrCreate('historyIds', trimmed);
        await UserDataStore.persist(KEY_HISTORY, trimmed);
      } else {
        AppStorage.setOrCreate('historyIds', next);
        await UserDataStore.persist(KEY_HISTORY, next);
      }
    } catch (err) {
      console.info('pushHistory failed: ' + String(err));
    }
  }

  private static parseIds(text: string): string[] {
    try {
      const arr: ESObject = JSON.parse(text);
      const raw: ESObject[] = arr as ESObject[];
      const out: string[] = [];
      for (const it of raw) {
        out.push(String(it));
      }
      return out;
    } catch (err) {
      return [] as string[];
    }
  }

  private static async persist(key: string, ids: string[]): Promise<void> {
    const p = UserDataStore.pref;
    if (p === null) {
      return;
    }
    try {
      await p.put(key, JSON.stringify(ids));
      await p.flush();
    } catch (err) {
      console.info('persist failed: ' + String(err));
    }
  }
}