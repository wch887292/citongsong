import { formatMs } from '../common/FormatUtil';
import { AppColors } from '../common/AppColors';
import { scaled } from '../common/AppFont';

/**
 * 播放进度条组件：直接订阅 AppStorage（currentMs / durationMs），
 * 避免父页面随 timeUpdate 高频刷新。拖动期间显示本地拖动值，松手后回调 onSeek。
 * P1-H4：时间文字接入长辈模式缩放。
 */
@Component
export struct ProgressSlider {
  @StorageProp('currentMs') currentMs: number = 0;
  @StorageProp('durationMs') durationMs: number = 0;
  @StorageProp('elderMode') elderMode: boolean = false;
  @State dragValue: number = -1;
  onSeek?: (ms: number) => void;

  private shownMs(): number {
    return this.dragValue >= 0 ? this.dragValue : this.currentMs;
  }

  build() {
    Column({ space: 4 }) {
      Slider({
        value: Math.min(this.shownMs(), Math.max(this.durationMs, 1)),
        min: 0,
        max: Math.max(this.durationMs, 1),
        style: SliderStyle.Outset
      })
        .selectedColor(AppColors.CITONG_RED)
        .trackColor(AppColors.CHIP_BORDER)
        .blockColor(AppColors.CITONG_RED)
        .width('92%')
        .onChange((value: number, mode: SliderChangeMode) => {
          if (mode === SliderChangeMode.Begin || mode === SliderChangeMode.Moving) {
            this.dragValue = value;
          } else if (mode === SliderChangeMode.End || mode === SliderChangeMode.Click) {
            this.dragValue = -1;
            if (this.onSeek !== undefined) {
              this.onSeek(Math.floor(value));
            }
          }
        })
      Row() {
        Text(formatMs(this.shownMs()))
          .fontSize(scaled(12, this.elderMode))
          .fontColor(AppColors.TEXT_SECONDARY)
        Blank()
        Text(formatMs(this.durationMs))
          .fontSize(scaled(12, this.elderMode))
          .fontColor(AppColors.TEXT_SECONDARY)
      }
      .width('92%')
    }
    .width('100%')
  }
}