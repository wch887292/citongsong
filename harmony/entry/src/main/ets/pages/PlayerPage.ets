import { router } from '@kit.ArkUI';
import { common } from '@kit.AbilityKit';
import { Track, LyricLine } from '../model/TrackModels';
import { TrackRepository } from '../data/TrackRepository';
import { PlayerManager, LoopMode, SPEED_VALUES } from '../player/PlayerManager';
import { UserDataStore } from '../store/UserDataStore';
import { LyricsView } from '../components/LyricsView';
import { ProgressSlider } from '../components/ProgressSlider';
import { AppColors } from '../common/AppColors';
import { scaled } from '../common/AppFont';

/**
 * 播放页（router 全屏跳转页）：
 * 封面区（刺桐红-海丝蓝渐变）+ 门类/管门/滚门/撩拍元信息 chips
 * + 三轨歌词 LyricsView + 进度条 + 播放控制（上一首/播放暂停/下一首）
 * + 循环模式 / 变速 / 收藏辅助控制。
 * 页内切上一首/下一首时通过 AppStorage currentTrackId 的 @Watch 自动刷新歌词与标题。
 */
@Entry
@Component
struct PlayerPage {
  @State track: Track | null = null;
  @State lyricLines: LyricLine[] = [];
  @StorageProp('currentTrackId') @Watch('onTrackIdChanged') trackId: string = '';
  @StorageProp('isPlaying') isPlaying: boolean = false;
  @StorageProp('favoriteIds') favoriteIds: string[] = [];
  @StorageProp('speedIdx') speedIdx: number = 2;
  @StorageProp('loopMode') loopModeNum: number = 0;
  @StorageProp('playError') playError: string = '';
  @StorageProp('elderMode') elderMode: boolean = false;

  aboutToAppear(): void {
    const params = router.getParams() as Record<string, string>;
    const id = params['trackId'] ?? '';
    this.applyTrack(id);
  }

  onTrackIdChanged(): void {
    this.applyTrack(this.trackId);
  }

  private async applyTrack(id: string): Promise<void> {
    let t = TrackRepository.getTrackById(id);
    if (t === null && id.length > 0) {
      try {
        const ctx = getContext(this) as common.UIAbilityContext;
        await TrackRepository.loadTracks(ctx);
        t = TrackRepository.getTrackById(id);
      } catch (err) {
        // 数据未就绪则维持空态
      }
    }
    this.track = t;
    this.lyricLines = t !== null ? t.lyrics : [];
  }

  private pm(): PlayerManager {
    return PlayerManager.getInstance();
  }

  private isFav(): boolean {
    return this.track !== null && this.favoriteIds.includes(this.track.id);
  }

  private loopText(): string {
    if (this.loopModeNum === LoopMode.LOOP_ONE) {
      return '单曲循环';
    }
    if (this.loopModeNum === LoopMode.LOOP_ALL) {
      return '列表循环';
    }
    return '顺序播放';
  }

  private speedText(): string {
    const idx = this.speedIdx >= 0 && this.speedIdx < SPEED_VALUES.length ? this.speedIdx : 2;
    return String(SPEED_VALUES[idx]) + 'x';
  }

  build() {
    Column() {
      // 顶部返回栏
      Row({ space: 10 }) {
        Text('←')
          .fontSize(scaled(24, this.elderMode))
          .fontColor(AppColors.TEXT_PRIMARY)
          .width(40)
          .height(40)
          .textAlign(TextAlign.Center)
          .onClick(() => {
            router.back();
          })
        Text(this.track !== null ? this.track.album : '播放器')
          .fontSize(scaled(16, this.elderMode))
          .fontColor(AppColors.TEXT_PRIMARY)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
        Text('')
          .width(40)
      }
      .width('100%')
      .padding({ left: 8, right: 8, top: 8 })

      // 封面区
      Column({ space: 8 }) {
        Text('♪')
          .fontSize(scaled(56, this.elderMode))
          .fontColor('#FFFFFF')
          .opacity(0.9)
        Text(this.track !== null ? this.track.titleZh : '尚未选择曲目')
          .fontSize(scaled(24, this.elderMode))
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
          .textAlign(TextAlign.Center)
          .width('100%')
        Text(this.track !== null ? this.track.titlePinyin : '点击曲库中任意曲目开始播放')
          .fontSize(scaled(14, this.elderMode))
          .fontColor('#FFFFFF')
          .opacity(0.85)
          .textAlign(TextAlign.Center)
          .width('100%')
        Text(this.track !== null ? this.track.artist + ' · ' + this.track.region + ' · ' + this.track.dialect : '')
          .fontSize(scaled(13, this.elderMode))
          .fontColor('#FFFFFF')
          .opacity(0.8)
          .textAlign(TextAlign.Center)
          .width('100%')
      }
      .width('92%')
      .padding({ top: 24, bottom: 24, left: 16, right: 16 })
      .borderRadius(20)
      .linearGradient({
        angle: 135,
        colors: [[AppColors.CITONG_RED, 0.0], [AppColors.HAI_SI_BLUE, 1.0]]
      })
      .margin({ top: 8 })

      // 元信息 chips
      Row({ space: 8 }) {
        this.metaChip('门类', this.track !== null ? this.track.type : '')
        this.metaChip('管门', this.track !== null ? this.track.guanmen : '')
        this.metaChip('滚门', this.track !== null ? this.track.gunmen : '')
        this.metaChip('撩拍', this.track !== null ? this.track.liaopai : '')
      }
      .width('92%')
      .justifyContent(FlexAlign.Center)
      .margin({ top: 12 })

      // H7：播放失败提示条 + 重试入口
      if (this.playError.length > 0) {
        Row({ space: 10 }) {
          Text(this.playError)
            .fontSize(scaled(13, this.elderMode))
            .fontColor('#FFFFFF')
            .layoutWeight(1)
          Text('重试')
            .fontSize(scaled(13, this.elderMode))
            .fontWeight(FontWeight.Medium)
            .fontColor(AppColors.CITONG_RED)
            .padding({ left: 14, right: 14, top: 6, bottom: 6 })
            .backgroundColor('#FFFFFF')
            .borderRadius(14)
            .onClick(() => {
              this.pm().retry();
            })
        }
        .width('92%')
        .padding({ left: 12, right: 10, top: 8, bottom: 8 })
        .backgroundColor(AppColors.CITONG_RED)
        .borderRadius(12)
        .margin({ top: 8 })
      }

      // 三轨歌词
      LyricsView({
        lyrics: this.lyricLines,
        onSeek: (ms: number) => {
          this.pm().seekTo(ms);
        }
      })
        .layoutWeight(1)
        .margin({ top: 8 })

      // 进度条
      ProgressSlider({
        onSeek: (ms: number) => {
          this.pm().seekTo(ms);
        }
      })
        .width('100%')

      // 主控制
      Row({ space: 24 }) {
        Text('上一首')
          .fontSize(scaled(14, this.elderMode))
          .fontColor(AppColors.TEXT_PRIMARY)
          .padding({ left: 16, right: 16, top: 10, bottom: 10 })
          .backgroundColor(AppColors.CARD_BG)
          .borderRadius(22)
          .border({ width: 1, color: AppColors.CHIP_BORDER })
          .onClick(() => {
            this.pm().playPrevious();
          })

        Text(this.isPlaying ? '暂停' : '播放')
          .fontSize(scaled(18, this.elderMode))
          .fontWeight(FontWeight.Medium)
          .fontColor('#FFFFFF')
          .padding({ left: 30, right: 30, top: 12, bottom: 12 })
          .backgroundColor(AppColors.CITONG_RED)
          .borderRadius(26)
          .onClick(() => {
            this.pm().togglePlay();
          })

        Text('下一首')
          .fontSize(scaled(14, this.elderMode))
          .fontColor(AppColors.TEXT_PRIMARY)
          .padding({ left: 16, right: 16, top: 10, bottom: 10 })
          .backgroundColor(AppColors.CARD_BG)
          .borderRadius(22)
          .border({ width: 1, color: AppColors.CHIP_BORDER })
          .onClick(() => {
            this.pm().playNext();
          })
      }
      .margin({ top: 10, bottom: 6 })

      // 辅助控制：循环模式 / 变速 / 收藏
      Row({ space: 24 }) {
        Text(this.loopText())
          .fontSize(scaled(13, this.elderMode))
          .fontColor(AppColors.HAI_SI_BLUE)
          .onClick(() => {
            this.pm().cycleLoopMode();
          })
        Text('变速 ' + this.speedText())
          .fontSize(scaled(13, this.elderMode))
          .fontColor(AppColors.HAI_SI_BLUE)
          .onClick(() => {
            this.pm().nextSpeed();
          })
        Text(this.isFav() ? '★ 已收藏' : '☆ 收藏')
          .fontSize(scaled(13, this.elderMode))
          .fontColor(this.isFav() ? AppColors.CITONG_RED : AppColors.TEXT_SECONDARY)
          .onClick(() => {
            const t = this.track;
            if (t !== null) {
              UserDataStore.toggleFavorite(t.id);
            }
          })
      }
      .margin({ bottom: 18 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(AppColors.WARM_BG)
  }

  @Builder
  metaChip(label: string, value: string) {
    if (value.length > 0) {
      Row({ space: 4 }) {
        Text(label)
          .fontSize(scaled(12, this.elderMode))
          .fontColor(AppColors.TEXT_SECONDARY)
        Text(value)
          .fontSize(scaled(12, this.elderMode))
          .fontWeight(FontWeight.Medium)
          .fontColor(AppColors.TEXT_PRIMARY)
      }
      .padding({ left: 10, right: 10, top: 4, bottom: 4 })
      .backgroundColor(AppColors.CARD_BG)
      .borderRadius(12)
      .border({ width: 1, color: AppColors.CHIP_BORDER })
    }
  }
}