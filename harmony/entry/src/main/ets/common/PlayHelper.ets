import { router } from '@kit.ArkUI';
import { Track } from '../model/TrackModels';
import { PlayerManager } from '../player/PlayerManager';
import { UserDataStore } from '../store/UserDataStore';

/**
 * 播放导航助手：统一"点击曲目 -> 播放 + 记录历史 + 跳转播放页"入口。
 */
export class PlayHelper {
  static async playAndOpen(track: Track, playlist: Track[]): Promise<void> {
    await PlayerManager.getInstance().play(track, playlist);
    UserDataStore.pushHistory(track.id);
    const params: Record<string, string> = { trackId: track.id };
    try {
      // P2：pushUrl 返回 Promise，失败也需捕获，避免未处理 rejection
      router.pushUrl({ url: 'pages/PlayerPage', params: params }).catch(() => {
        console.info('pushUrl PlayerPage failed');
      });
    } catch (err) {
      console.info('pushUrl PlayerPage failed');
    }
  }

  static async playOnly(track: Track, playlist: Track[]): Promise<void> {
    await PlayerManager.getInstance().play(track, playlist);
    UserDataStore.pushHistory(track.id);
  }
}