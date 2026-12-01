import { router } from '@kit.ArkUI';
import { HomePage } from './HomePage';
import { LibraryPage } from './LibraryPage';
import { MinePage } from './MinePage';
import { AppColors } from '../common/AppColors';
import { scaled } from '../common/AppFont';
import { TrackRepository } from '../data/TrackRepository';
import { PlayerManager } from '../player/PlayerManager';

/**
 * 应用主页面：Tabs 承载三个页签（首页 / 曲库 / 我的）。
 * 播放页不做页签，通过点击曲目或迷你播放条路由跳转 pages/PlayerPage 全屏进入。
 * P1-H3：底部悬浮全局迷你播放条——离开播放页后仍可查看当前曲目、
 * 切换播放/暂停/下一首并一键回到播放页。
 */
@Entry
@Component
struct Index {
  @State tabIndex: number = 0;
  @StorageProp('currentTrackId') currentTrackId: string = '';
  @StorageProp('isPlaying') isPlaying: boolean = false;
  @StorageProp('elderMode') elderMode: boolean = false;

  private pm(): PlayerManager {
    return PlayerManager.getInstance();
  }

  private currentTitle(): string {
    const t = TrackRepository.getTrackById(this.currentTrackId);
    return t !== null ? t.titleZh : '播放中';
  }

  private currentSub(): string {
    const t = TrackRepository.getTrackById(this.currentTrackId);
    if (t === null) {
      return '';
    }
    return t.artist + ' · ' + t.album;
  }

  private openPlayer(): void {
    router.pushUrl({
      url: 'pages/PlayerPage',
      params: { trackId: this.currentTrackId } as Record<string, string>
    }).catch(() => {
    });
  }

  @Builder
  miniPlayer() {
    if (this.currentTrackId !== '') {
      Row({ space: 10 }) {
        // 左侧信息区：点击进入播放页
        Column({ space: 2 }) {
          Text(this.currentTitle())
            .fontSize(scaled(14, this.elderMode))
            .fontWeight(FontWeight.Medium)
            .fontColor(AppColors.TEXT_PRIMARY)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          Text(this.currentSub())
            .fontSize(scaled(11, this.elderMode))
            .fontColor(AppColors.TEXT_SECONDARY)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        .onClick(() => {
          this.openPlayer();
        })

        Text(this.isPlaying ? '⏸' : '▶')
          .fontSize(scaled(20, this.elderMode))
          .fontColor(AppColors.CITONG_RED)
          .width(40)
          .height(40)
          .textAlign(TextAlign.Center)
          .onClick(() => {
            this.pm().togglePlay();
          })

        Text('⏭')
          .fontSize(scaled(18, this.elderMode))
          .fontColor(AppColors.TEXT_PRIMARY)
          .width(40)
          .height(40)
          .textAlign(TextAlign.Center)
          .onClick(() => {
            this.pm().playNext();
          })
      }
      .width('94%')
      .padding({ left: 14, right: 8, top: 8, bottom: 8 })
      .backgroundColor(AppColors.CARD_BG)
      .borderRadius(16)
      .border({ width: 1, color: AppColors.CHIP_BORDER })
      .shadow({ radius: 8, color: 'rgba(0,0,0,0.12)', offsetX: 0, offsetY: 2 })
      .margin({ bottom: 62 })
    }
  }

  @Builder
  tabBarBuilder(idx: number, label: string) {
    Column() {
      Text(label)
        .fontSize(scaled(14, this.elderMode))
        .fontWeight(this.tabIndex === idx ? FontWeight.Bold : FontWeight.Normal)
        .fontColor(this.tabIndex === idx ? AppColors.CITONG_RED : AppColors.TEXT_SECONDARY)
    }
    .justifyContent(FlexAlign.Center)
    .width('100%')
    .height('100%')
  }

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      Tabs({ barPosition: BarPosition.End }) {
        TabContent() {
          HomePage()
        }
        .tabBar(this.tabBarBuilder(0, '首页'))

        TabContent() {
          LibraryPage()
        }
        .tabBar(this.tabBarBuilder(1, '曲库'))

        TabContent() {
          MinePage()
        }
        .tabBar(this.tabBarBuilder(2, '我的'))
      }
      .barMode(BarMode.Fixed)
      .onChange((i: number) => {
        this.tabIndex = i;
      })
      .backgroundColor(AppColors.WARM_BG)
      .width('100%')
      .height('100%')

      // P1-H3：全局迷你播放条
      this.miniPlayer()
    }
    .width('100%')
    .height('100%')
  }
}
