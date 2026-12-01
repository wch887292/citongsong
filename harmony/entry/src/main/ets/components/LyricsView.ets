import { LyricLine } from '../model/TrackModels';
import { AppColors } from '../common/AppColors';
import { scaled } from '../common/AppFont';

/**
 * 三轨歌词组件（自定义组件）：
 * - 传入歌词行数组 lyrics 与（经 AppStorage 同步的）当前播放毫秒数 currentMs；
 * - 当前行：汉字放大高亮，并展开显示拼音行与释义行；
 * - 非当前行：仅显示汉字行；
 * - 点击任意行回调 onSeek(startMs) 跳转播放位置；
 * - currentMs 由 PlayerManager.timeUpdate 写入 AppStorage 驱动（回调驱动，非轮询定时器）；
 * - 当前行变化时通过 Scroller.scrollToIndex 自动滚动居中。
 */
@Component
export struct LyricsView {
  @Prop @Watch('onLyricsChanged') lyrics: LyricLine[] = [];
  @StorageProp('currentMs') @Watch('onMsChanged') currentMs: number = 0;
  @StorageProp('elderMode') elderMode: boolean = false;
  @StorageProp('showPinyin') showPinyin: boolean = true;
  @StorageProp('showMandarin') showMandarin: boolean = true;
  @State activeIdx: number = -1;
  onSeek?: (ms: number) => void;
  private scroller: Scroller = new Scroller();

  aboutToAppear(): void {
    this.recalc();
  }

  onLyricsChanged(): void {
    this.activeIdx = -1;
    this.recalc();
  }

  onMsChanged(): void {
    this.recalc();
  }

  private recalc(): void {
    const idx = this.findIndex(this.currentMs);
    if (idx !== this.activeIdx) {
      this.activeIdx = idx;
      if (idx >= 0) {
        try {
          this.scroller.scrollToIndex(idx, true, ScrollAlign.CENTER);
        } catch (err) {
          // 列表尚未完成布局时忽略
        }
      }
    }
  }

  private findIndex(ms: number): number {
    const arr = this.lyrics;
    for (let i = arr.length - 1; i >= 0; i--) {
      if (ms >= arr[i].startMs) {
        return i;
      }
    }
    return -1;
  }

  build() {
    if (this.lyrics.length === 0) {
      Column() {
        Text('暂无歌词')
          .fontSize(scaled(14, this.elderMode))
          .fontColor(AppColors.TEXT_SECONDARY)
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)
      .padding(24)
    } else {
      List({ scroller: this.scroller, space: 14 }) {
        ForEach(this.lyrics, (line: LyricLine, idx: number) => {
          ListItem() {
            Column({ space: 4 }) {
              Text(line.hanzi.length > 0 ? line.hanzi : '· · ·')
                .fontSize(idx === this.activeIdx ? scaled(22, this.elderMode) : scaled(17, this.elderMode))
                .fontWeight(idx === this.activeIdx ? FontWeight.Bold : FontWeight.Normal)
                .fontColor(idx === this.activeIdx ? AppColors.CITONG_RED : AppColors.TEXT_PRIMARY)
                .textAlign(TextAlign.Center)
                .width('100%')
              if (idx === this.activeIdx && this.showPinyin) {
                Text(line.pinyin)
                  .fontSize(scaled(14, this.elderMode))
                  .fontColor(AppColors.HAI_SI_BLUE)
                  .textAlign(TextAlign.Center)
                  .width('100%')
              }
              if (idx === this.activeIdx && this.showMandarin) {
                Text('释义：' + line.mandarin)
                  .fontSize(scaled(13, this.elderMode))
                  .fontColor(AppColors.TEXT_SECONDARY)
                  .textAlign(TextAlign.Center)
                  .width('100%')
              }
            }
            .width('100%')
            .onClick(() => {
              if (this.onSeek !== undefined) {
                this.onSeek(line.startMs);
              }
            })
          }
        }, (line: LyricLine) => line.startMs.toString() + '_' + line.hanzi)
      }
      .width('100%')
      .scrollBar(BarState.Off)
      .padding({ left: 20, right: 20, top: 10, bottom: 10 })
    }
  }
}