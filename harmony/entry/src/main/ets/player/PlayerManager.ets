import { media } from '@kit.MediaKit';
import { audio } from '@kit.AudioKit';
import { common, BusinessError } from '@kit.AbilityKit';
import { Track } from '../model/TrackModels';
import { MediaSessionHelper } from '../session/MediaSessionHelper';
import { UserDataStore } from '../store/UserDataStore';

/**
 * 变速档位显示值（与 Android 端档位一致）。
 * 注意：下标不能直接当 media.PlaybackSpeed 传给 setSpeed——
 * 官方枚举为 0:0.75x 1:1.0x 2:1.25x 3:1.75x 4:2.0x 5:0.5x，
 * 与显示速率不是同一顺序，必须经 SPEED_ENUMS 映射。
 */
export const SPEED_VALUES: number[] = [0.5, 0.75, 1.0, 1.25, 1.5, 2.0];

/** 与 SPEED_VALUES 一一对应的 AVPlayer 倍速枚举。 */
const SPEED_ENUMS: media.PlaybackSpeed[] = [
  media.PlaybackSpeed.SPEED_FORWARD_0_50_X,
  media.PlaybackSpeed.SPEED_FORWARD_0_75_X,
  media.PlaybackSpeed.SPEED_FORWARD_1_00_X,
  media.PlaybackSpeed.SPEED_FORWARD_1_25_X,
  media.PlaybackSpeed.SPEED_FORWARD_1_50_X,
  media.PlaybackSpeed.SPEED_FORWARD_2_00_X
];

export enum LoopMode {
  ORDER = 0,     // 顺序播放（播完列表即停）
  LOOP_ONE = 1,  // 单曲循环（AVPlayer.loop）
  LOOP_ALL = 2   // 列表循环
}

const SEEKABLE_STATES: string[] = ['prepared', 'playing', 'paused', 'completed'];

/**
 * 播放管理器（单例）：封装 @ohos.media.avplayer 全生命周期。
 * 状态同步约定（AppStorage 键）：
 *   currentTrackId:string  currentMs:number  durationMs:number
 *   isPlaying:boolean      speedIdx:number   loopMode:number
 * 音频来源：rawfile/audio/<audioPath>，经 resourceManager.getRawFdSync 以 fdSrc 注入。
 * 注意：seek 后 AVPlayer 倍速会被系统重置为 1.0x，故每次 seek 后重新 applySpeed。
 */
export class PlayerManager {
  private static instance: PlayerManager | null = null;
  private avPlayer: media.AVPlayer | null = null;
  private context: common.UIAbilityContext | null = null;
  private playlist: Track[] = [];
  private playIndex: number = -1;
  private loopMode: LoopMode = LoopMode.ORDER;
  private speedIdx: number = 2; // 默认 1.0x
  private listenersBound: boolean = false;
  private lastSessionSyncMs: number = 0; // 媒体控制中心进度节流同步

  private constructor() {
  }

  static getInstance(): PlayerManager {
    if (PlayerManager.instance === null) {
      PlayerManager.instance = new PlayerManager();
    }
    return PlayerManager.instance;
  }

  init(context: common.UIAbilityContext): void {
    this.context = context;
    AppStorage.setOrCreate('currentTrackId', '');
    AppStorage.setOrCreate('currentMs', 0);
    AppStorage.setOrCreate('durationMs', 0);
    AppStorage.setOrCreate('isPlaying', false);
    AppStorage.setOrCreate('speedIdx', this.speedIdx);
    AppStorage.setOrCreate('loopMode', this.loopMode as number);
    AppStorage.setOrCreate('playError', '');
    // P1-H3：创建媒体会话，接收系统控制中心下发的播放控制命令
    MediaSessionHelper.getInstance().setup(
      context,
      () => { this.togglePlay(); },
      () => { this.togglePlay(); },
      () => { this.playNext(); },
      () => { this.playPrevious(); },
      (ms: number) => { this.seekTo(ms); }
    ).catch(() => {
    });
  }

  /** 把当前播放状态同步到媒体控制中心（进度/播放态/倍速）。 */
  private syncSession(playing: boolean): void {
    const ms = AppStorage.get<number>('currentMs') ?? 0;
    const idx = this.speedIdx >= 0 && this.speedIdx < SPEED_VALUES.length ? this.speedIdx : 2;
    MediaSessionHelper.getInstance().updatePlaybackState(playing, ms, SPEED_VALUES[idx]);
  }

  /**
   * H7：把播放失败透出到 UI（playError 非空时页面显示错误条与重试入口），
   * 不再静默吞掉异常让用户以为"点歌没声音"。
   */
  private fail(message: string): void {
    AppStorage.setOrCreate('isPlaying', false);
    AppStorage.setOrCreate('playError', message);
  }

  /** H7：清错误并对当前曲目重新发起播放。 */
  retry(): void {
    AppStorage.setOrCreate('playError', '');
    const t: Track | undefined = this.playlist[this.playIndex];
    if (t === undefined) {
      return;
    }
    AppStorage.setOrCreate('currentMs', 0);
    this.startPlayback(t);
  }

  getCurrentTrackId(): string {
    return AppStorage.get<string>('currentTrackId') ?? '';
  }

  async play(track: Track, playlist?: Track[]): Promise<void> {
    try {
      if (playlist !== undefined && playlist.length > 0) {
        this.playlist = playlist;
        const i = this.indexOf(track.id);
        this.playIndex = i >= 0 ? i : 0;
      } else if (this.playlist.length === 0) {
        this.playlist = [track];
        this.playIndex = 0;
      } else {
        const i = this.indexOf(track.id);
        this.playIndex = i >= 0 ? i : 0;
      }
      const target: Track = this.playlist[this.playIndex] ?? track;
      AppStorage.setOrCreate('currentTrackId', target.id);
      AppStorage.setOrCreate('currentMs', 0);
      AppStorage.setOrCreate('durationMs', target.durationMs > 0 ? target.durationMs : 0);
      // P1-H3：切歌即更新媒体控制中心的曲目信息
      MediaSessionHelper.getInstance().updateMetadata(target);
      await this.startPlayback(target);
    } catch (err) {
      console.info('play failed: ' + String(err));
      this.fail('播放启动失败，请重试');
    }
  }

  async togglePlay(): Promise<void> {
    const player = this.avPlayer;
    if (player === null) {
      return;
    }
    try {
      const st = player.state;
      if (st === 'playing') {
        await player.pause();
      } else if (st === 'paused' || st === 'prepared' || st === 'completed') {
        await player.play();
      }
    } catch (err) {
      console.info('togglePlay failed: ' + String(err));
    }
  }

  async seekTo(ms: number): Promise<void> {
    const player = this.avPlayer;
    if (player === null) {
      return;
    }
    try {
      const st = player.state;
      if (SEEKABLE_STATES.indexOf(st) >= 0) {
        // 钳制到 [0, duration]，防止越界 seek
        const dur = AppStorage.get<number>('durationMs') ?? 0;
        let target = Math.max(0, Math.floor(ms));
        if (dur > 0 && target > dur) {
          target = dur;
        }
        await player.seek(target, media.SeekMode.SEEK_PREV_SYNC);
        AppStorage.setOrCreate('currentMs', target);
        this.applySpeed(player); // seek 会重置倍速，重新应用
        this.syncSession((AppStorage.get<boolean>('isPlaying') ?? false));
      }
    } catch (err) {
      console.info('seekTo failed: ' + String(err));
    }
  }

  nextSpeed(): void {
    const next = (this.speedIdx + 1) % SPEED_VALUES.length;
    this.setSpeedIndex(next);
  }

  setSpeedIndex(idx: number): void {
    if (idx < 0 || idx >= SPEED_VALUES.length) {
      return;
    }
    this.speedIdx = idx;
    AppStorage.setOrCreate('speedIdx', idx);
    // P2：倍速档位持久化，重启后恢复
    UserDataStore.setSpeedIdx(idx);
    this.applySpeed(this.avPlayer);
    this.syncSession((AppStorage.get<boolean>('isPlaying') ?? false));
  }

  /** P2：启动时由 EntryAbility 在 UserDataStore.init 完成后调用，恢复持久化的倍速档位。 */
  restoreSpeedIdx(idx: number): void {
    if (idx < 0 || idx >= SPEED_VALUES.length || idx === this.speedIdx) {
      return;
    }
    this.speedIdx = idx;
    AppStorage.setOrCreate('speedIdx', idx);
    this.applySpeed(this.avPlayer);
    this.syncSession((AppStorage.get<boolean>('isPlaying') ?? false));
  }

  getSpeedIdx(): number {
    return this.speedIdx;
  }

  cycleLoopMode(): void {
    if (this.loopMode === LoopMode.ORDER) {
      this.loopMode = LoopMode.LOOP_ONE;
    } else if (this.loopMode === LoopMode.LOOP_ONE) {
      this.loopMode = LoopMode.LOOP_ALL;
    } else {
      this.loopMode = LoopMode.ORDER;
    }
    const player = this.avPlayer;
    if (player !== null) {
      try {
        player.loop = (this.loopMode === LoopMode.LOOP_ONE);
      } catch (err) {
        console.info('set loop failed: ' + String(err));
      }
    }
    AppStorage.setOrCreate('loopMode', this.loopMode as number);
  }

  async playNext(): Promise<void> {
    await this.step(1);
  }

  async playPrevious(): Promise<void> {
    await this.step(-1);
  }

  async release(): Promise<void> {
    MediaSessionHelper.getInstance().destroy();
    const player = this.avPlayer;
    this.avPlayer = null;
    // P2：复位监听绑定标记，避免二次创建播放器时跳过监听注册
    this.listenersBound = false;
    if (player !== null) {
      try {
        await player.release();
      } catch (err) {
        console.info('release failed: ' + String(err));
      }
    }
  }

  // ------------------------------------------------------------------

  private indexOf(id: string): number {
    for (let i = 0; i < this.playlist.length; i++) {
      if (this.playlist[i].id === id) {
        return i;
      }
    }
    return -1;
  }

  private async startPlayback(track: Track): Promise<void> {
    if (this.context === null) {
      return;
    }
    try {
      if (this.avPlayer === null) {
        const created: media.AVPlayer = await media.createAVPlayer();
        // H2：声明音乐流用途，让系统按媒体播放路由音频焦点
        try {
          const info: audio.AudioRendererInfo = {
            usage: audio.AudioStreamUsage.STREAM_USAGE_MUSIC,
            rendererFlags: 0
          };
          created.audioRendererInfo = info;
        } catch (err) {
          console.info('set audioRendererInfo failed: ' + String(err));
        }
        this.avPlayer = created;
        this.bindListeners(created);
      }
      const player: media.AVPlayer = this.avPlayer;
      player.reset(); // 回到 idle，允许换源
      const path = 'audio/' + track.audioPath;
      const fdInfo = this.context.resourceManager.getRawFdSync(path);
      player.fdSrc = { fd: fdInfo.fd, offset: fdInfo.offset, length: fdInfo.length };
      // 后续状态流转：idle -> initialized -> prepared -> playing，由 bindListeners 驱动
    } catch (err) {
      console.info('startPlayback failed: ' + String(err));
      this.fail('音频加载失败，请重试');
    }
  }

  private bindListeners(player: media.AVPlayer): void {
    if (this.listenersBound) {
      return;
    }
    this.listenersBound = true;

    player.on('stateChange', async (state: string) => {
      if (state === 'initialized') {
        try {
          await player.prepare();
        } catch (err) {
          console.info('prepare failed: ' + String(err));
        }
      } else if (state === 'prepared') {
        try {
          player.loop = (this.loopMode === LoopMode.LOOP_ONE);
          this.applySpeed(player);
          await player.play();
        } catch (err) {
          console.info('play after prepared failed: ' + String(err));
        }
      } else if (state === 'playing') {
        AppStorage.setOrCreate('isPlaying', true);
        // P1-H3：进入播放即确保后台长时任务，退后台不断播
        MediaSessionHelper.getInstance().startBackgroundTask();
        this.lastSessionSyncMs = Date.now();
        this.syncSession(true);
      } else if (state === 'paused') {
        AppStorage.setOrCreate('isPlaying', false);
        this.syncSession(false);
        MediaSessionHelper.getInstance().stopBackgroundTask();
      } else if (state === 'completed') {
        AppStorage.setOrCreate('isPlaying', false);
        this.syncSession(false);
        this.handleCompleted();
      } else if (state === 'error') {
        AppStorage.setOrCreate('isPlaying', false);
        MediaSessionHelper.getInstance().stopBackgroundTask();
      }
    });

    player.on('timeUpdate', (ms: number) => {
      AppStorage.setOrCreate('currentMs', ms);
      // P1-H3：每 5 秒节流同步一次进度到媒体控制中心
      const now = Date.now();
      if (now - this.lastSessionSyncMs >= 5000) {
        this.lastSessionSyncMs = now;
        this.syncSession(true);
      }
    });

    player.on('durationUpdate', (d: number) => {
      if (d > 0) {
        AppStorage.setOrCreate('durationMs', d);
      }
    });

    // H2：音频焦点打断（来电、系统抢占等）——暂停时同步 UI 状态
    player.on('audioInterrupt', (event: media.InterruptEvent) => {
      if (event.eventType === media.InterruptEventType.INTERRUPT_TYPE_BEGIN) {
        if (event.hintType === media.InterruptHint.INTERRUPT_HINT_PAUSE ||
            event.hintType === media.InterruptHint.INTERRUPT_HINT_STOP) {
          AppStorage.setOrCreate('isPlaying', false);
        }
      }
    });

    player.on('error', (err: BusinessError) => {
      console.info('AVPlayer error: ' + JSON.stringify(err));
      this.fail('播放出错，请重试');
    });
  }

  private handleCompleted(): void {
    if (this.playlist.length === 0) {
      return;
    }
    if (this.loopMode === LoopMode.LOOP_ONE) {
      // 兜底：loop 属性未生效时手动回零重播
      const player = this.avPlayer;
      if (player !== null) {
        player.seek(0, media.SeekMode.SEEK_PREV_SYNC).then(() => {
          return player.play();
        }).catch(() => {
          console.info('replay loop one failed');
        });
      }
      return;
    }
    const last = this.playIndex >= this.playlist.length - 1;
    if (this.loopMode === LoopMode.ORDER && last) {
      AppStorage.setOrCreate('currentMs', 0);
      // 顺序播放到列表末尾：释放后台长时任务
      MediaSessionHelper.getInstance().stopBackgroundTask();
      return;
    }
    this.playNext();
  }

  private async step(dir: number): Promise<void> {
    if (this.playlist.length === 0) {
      return;
    }
    let next = this.playIndex + dir;
    if (next >= this.playlist.length) {
      if (this.loopMode === LoopMode.LOOP_ALL) {
        next = 0;
      } else {
        return;
      }
    }
    if (next < 0) {
      if (this.loopMode === LoopMode.LOOP_ALL) {
        next = this.playlist.length - 1;
      } else {
        return;
      }
    }
    this.playIndex = next;
    const t: Track = this.playlist[next];
    AppStorage.setOrCreate('currentTrackId', t.id);
    AppStorage.setOrCreate('currentMs', 0);
    AppStorage.setOrCreate('durationMs', t.durationMs > 0 ? t.durationMs : 0);
    // P1-H3：切歌同步媒体控制中心曲目信息
    MediaSessionHelper.getInstance().updateMetadata(t);
    await this.startPlayback(t);
  }

  private applySpeed(player: media.AVPlayer | null): void {
    if (player === null) {
      return;
    }
    try {
      const idx = this.speedIdx >= 0 && this.speedIdx < SPEED_ENUMS.length ? this.speedIdx : 2;
      player.setSpeed(SPEED_ENUMS[idx]);
    } catch (err) {
      console.info('setSpeed failed: ' + String(err));
    }
  }
}