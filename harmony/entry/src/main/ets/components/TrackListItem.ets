import { Track } from '../model/TrackModels';
import { formatMs } from '../common/FormatUtil';
import { AppColors } from '../common/AppColors';
import { scaled } from '../common/AppFont';

/**
 * 曲目列表条目：封面块 + 标题 + 艺术家/专辑 + 时长 + 收藏星标。
 * - 整行点击触发 onPlay（播放并进入播放页）；
 * - 星标点击触发 onToggleFav（stopPropagation 防止冒泡）；
 * - 正在播放的条目高亮显示（跟随 AppStorage currentTrackId）；
 * - 字号随长辈模式缩放（elderMode）。
 */
@Component
export struct TrackListItem {
  track: Track | null = null;
  onPlay?: (t: Track) => void;
  onToggleFav?: (id: string) => void;
  @StorageProp('currentTrackId') playingId: string = '';
  @StorageProp('favoriteIds') favoriteIds: string[] = [];
  @StorageProp('elderMode') elderMode: boolean = false;

  private isCurrent(): boolean {
    return this.track !== null && this.track.id === this.playingId;
  }

  private isFav(): boolean {
    return this.track !== null && this.favoriteIds.includes(this.track.id);
  }

  build() {
    Row({ space: 12 }) {
      Column() {
        Text(this.track !== null && this.track.type.length > 0 ? this.track.type.substring(0, 1) : '曲')
          .fontSize(scaled(18, this.elderMode))
          .fontColor('#FFFFFF')
      }
      .width(44)
      .height(44)
      .justifyContent(FlexAlign.Center)
      .borderRadius(10)
      .backgroundColor(this.isCurrent() ? AppColors.HAI_SI_BLUE : AppColors.CITONG_RED)

      Column({ space: 3 }) {
        Text(this.track !== null ? this.track.titleZh : '')
          .fontSize(scaled(16, this.elderMode))
          .fontWeight(this.isCurrent() ? FontWeight.Bold : FontWeight.Normal)
          .fontColor(this.isCurrent() ? AppColors.CITONG_RED : AppColors.TEXT_PRIMARY)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
        Text(this.track !== null ? this.track.artist + ' · ' + this.track.album : '')
          .fontSize(scaled(12, this.elderMode))
          .fontColor(AppColors.TEXT_SECONDARY)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      Text(this.track !== null ? formatMs(this.track.durationMs) : '')
        .fontSize(scaled(12, this.elderMode))
        .fontColor(AppColors.TEXT_SECONDARY)

      Text(this.isFav() ? '★' : '☆')
        .fontSize(scaled(18, this.elderMode))
        .fontColor(this.isFav() ? AppColors.CITONG_RED : AppColors.TEXT_SECONDARY)
        .padding(4)
        .onClick((e: ClickEvent) => {
          e.stopPropagation();
          if (this.track !== null && this.onToggleFav !== undefined) {
            this.onToggleFav(this.track.id);
          }
        })
    }
    .width('100%')
    .padding({ left: 8, right: 8, top: 8, bottom: 8 })
    .borderRadius(12)
    .backgroundColor(this.isCurrent() ? AppColors.CURRENT_BG : AppColors.CARD_BG)
    .onClick(() => {
      if (this.track !== null && this.onPlay !== undefined) {
        this.onPlay(this.track);
      }
    })
  }
}