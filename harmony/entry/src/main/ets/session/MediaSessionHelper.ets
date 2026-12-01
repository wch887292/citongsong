import { avSession } from '@kit.AVSessionKit';
import { common } from '@kit.AbilityKit';
import { backgroundTaskManager } from '@kit.BackgroundTaskKit';
import { Track } from '../model/TrackModels';

/**
 * 媒体会话 + 后台长时任务封装（P1-H3）：
 * - AVSession：把曲目信息与播放状态同步到系统媒体控制中心（通知栏/控制中心），
 *   并接收系统下发的播放/暂停/上下曲/seek 控制命令；
 * - 长时任务 AUDIO_PLAYBACK：应用退后台后允许继续播放。
 * 所有失败均降级为日志，不影响前台播放主链路。
 */
export class MediaSessionHelper {
  private static instance: MediaSessionHelper | null = null;
  private session: avSession.AVSession | null = null;
  private context: common.UIAbilityContext | null = null;
  private taskRunning: boolean = false;

  private constructor() {
  }

  static getInstance(): MediaSessionHelper {
    if (MediaSessionHelper.instance === null) {
      MediaSessionHelper.instance = new MediaSessionHelper();
    }
    return MediaSessionHelper.instance;
  }

  /**
   * 创建会话并注册系统控制命令回调。
   * 回调直接转交 PlayerManager 的播放控制方法（箭头函数由调用方保证 this 绑定）。
   */
  async setup(context: common.UIAbilityContext,
              onPlay: () => void, onPause: () => void,
              onNext: () => void, onPrev: () => void,
              onSeek: (ms: number) => void): Promise<void> {
    this.context = context;
    if (this.session !== null) {
      return;
    }
    try {
      const session = await avSession.createAVSession(context, 'citonsong_playback', 'audio');
      session.on('play', () => onPlay());
      session.on('pause', () => onPause());
      session.on('playNext', () => onNext());
      session.on('playPrevious', () => onPrev());
      session.on('seek', (time: number) => onSeek(time));
      await session.activate();
      this.session = session;
    } catch (err) {
      console.info('AVSession setup failed: ' + String(err));
    }
  }

  /** 更新媒体控制中心的曲目信息（切歌时调用）。 */
  updateMetadata(track: Track): void {
    const s = this.session;
    if (s === null) {
      return;
    }
    try {
      const meta: avSession.AVMetadata = {
        assetId: track.id,
        title: track.titleZh,
        artist: track.artist,
        album: track.album,
        duration: track.durationMs
      };
      s.setAVMetadata(meta).catch(() => {
      });
    } catch (err) {
      console.info('setAVMetadata failed: ' + String(err));
    }
  }

  /** 更新播放状态（播放/暂停、进度、倍速），供控制中心展示。 */
  updatePlaybackState(playing: boolean, positionMs: number, speed: number): void {
    const s = this.session;
    if (s === null) {
      return;
    }
    try {
      const pos: avSession.AVPlaybackPosition = { elapsedTime: positionMs };
      const state: avSession.AVPlaybackState = {
        state: playing ? avSession.PlaybackState.PLAYBACK_STATE_PLAYING
          : avSession.PlaybackState.PLAYBACK_STATE_PAUSED,
        position: pos,
        speed: speed
      };
      s.setAVPlaybackState(state).catch(() => {
      });
    } catch (err) {
      console.info('setAVPlaybackState failed: ' + String(err));
    }
  }

  /** 申请后台长时任务（音频播放），应用退后台后播放不中断。 */
  startBackgroundTask(): void {
    const ctx = this.context;
    if (ctx === null || this.taskRunning) {
      return;
    }
    try {
      backgroundTaskManager.startBackgroundRunning(ctx, backgroundTaskManager.BackgroundMode.AUDIO_PLAYBACK)
        .then(() => {
          this.taskRunning = true;
        })
        .catch((err: Error) => {
          console.info('startBackgroundRunning failed: ' + String(err));
        });
    } catch (err) {
      console.info('startBackgroundTask failed: ' + String(err));
    }
  }

  /** 停止后台长时任务（暂停/播完/出错时调用，避免无谓占用）。 */
  stopBackgroundTask(): void {
    const ctx = this.context;
    if (ctx === null || !this.taskRunning) {
      return;
    }
    try {
      backgroundTaskManager.stopBackgroundRunning(ctx)
        .then(() => {
          this.taskRunning = false;
        })
        .catch((err: Error) => {
          console.info('stopBackgroundRunning failed: ' + String(err));
        });
    } catch (err) {
      console.info('stopBackgroundTask failed: ' + String(err));
    }
  }

  destroy(): void {
    this.stopBackgroundTask();
    const s = this.session;
    this.session = null;
    if (s !== null) {
      s.destroy().catch(() => {
      });
    }
  }
}
