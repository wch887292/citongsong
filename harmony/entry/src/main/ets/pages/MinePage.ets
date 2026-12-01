import { common } from '@kit.AbilityKit';
import { Track } from '../model/TrackModels';
import { TrackRepository } from '../data/TrackRepository';
import { TrackListItem } from '../components/TrackListItem';
import { PlayHelper } from '../common/PlayHelper';
import { UserDataStore } from '../store/UserDataStore';
import { AppColors } from '../common/AppColors';
import { scaled } from '../common/AppFont';

/**
 * 我的页：长辈模式开关 + 收藏列表 / 最近播放（分段切换）。
 * 数据来源：AppStorage（favoriteIds / historyIds / elderMode），曲目对象经 TrackRepository 反查。
 */
@Component
export struct MinePage {
  @StorageProp('favoriteIds') favoriteIds: string[] = [];
  @StorageProp('historyIds') historyIds: string[] = [];
  @StorageProp('elderMode') elderMode: boolean = false;
  @StorageProp('showPinyin') showPinyin: boolean = true;
  @StorageProp('showMandarin') showMandarin: boolean = true;
  @State segment: number = 0; // 0=收藏 1=最近播放

  aboutToAppear(): void {
    this.ensureLoaded();
  }

  private async ensureLoaded(): Promise<void> {
    try {
      const ctx = getContext(this) as common.UIAbilityContext;
      await TrackRepository.loadTracks(ctx);
    } catch (err) {
      // 数据未就绪时列表自然为空，显示空态即可
    }
  }

  private favTracks(): Track[] {
    const out: Track[] = [];
    for (const id of this.favoriteIds) {
      const t = TrackRepository.getTrackById(id);
      if (t !== null) {
        out.push(t);
      }
    }
    return out;
  }

  private historyTracks(): Track[] {
    const out: Track[] = [];
    for (const id of this.historyIds) {
      const t = TrackRepository.getTrackById(id);
      if (t !== null) {
        out.push(t);
      }
    }
    return out;
  }

  private currentList(): Track[] {
    return this.segment === 0 ? this.favTracks() : this.historyTracks();
  }

  build() {
    Column() {
      Text('我的')
        .fontSize(scaled(26, this.elderMode))
        .fontWeight(FontWeight.Bold)
        .fontColor(AppColors.CITONG_RED)
        .width('100%')
        .padding({ left: 20, top: 16, bottom: 10 })

      // P1-H4：长辈模式开关（字号全局放大 1.25 倍，持久化保存）
      Row({ space: 12 }) {
        Column({ space: 2 }) {
          Text('长辈模式')
            .fontSize(scaled(16, this.elderMode))
            .fontWeight(FontWeight.Medium)
            .fontColor(AppColors.TEXT_PRIMARY)
          Text('放大页面文字，方便长辈使用')
            .fontSize(scaled(12, this.elderMode))
            .fontColor(AppColors.TEXT_SECONDARY)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Toggle({ type: ToggleType.Switch, isOn: this.elderMode })
          .selectedColor(AppColors.CITONG_RED)
          .onChange((on: boolean) => {
            UserDataStore.setElderMode(on);
          })
      }
      .width('100%')
      .padding(14)
      .backgroundColor(AppColors.CARD_BG)
      .borderRadius(14)
      .margin({ left: 16, right: 16, bottom: 12 })

      // P1-H5：三轨对照歌词的拼音/释义行开关（持久化保存）
      Row({ space: 12 }) {
        Column({ space: 2 }) {
          Text('歌词拼音对照')
            .fontSize(scaled(16, this.elderMode))
            .fontWeight(FontWeight.Medium)
            .fontColor(AppColors.TEXT_PRIMARY)
          Text('播放页歌词行下方显示台罗拼音')
            .fontSize(scaled(12, this.elderMode))
            .fontColor(AppColors.TEXT_SECONDARY)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Toggle({ type: ToggleType.Switch, isOn: this.showPinyin })
          .selectedColor(AppColors.CITONG_RED)
          .onChange((on: boolean) => {
            UserDataStore.setShowPinyin(on);
          })
      }
      .width('100%')
      .padding(14)
      .backgroundColor(AppColors.CARD_BG)
      .borderRadius(14)
      .margin({ left: 16, right: 16, bottom: 12 })

      Row({ space: 12 }) {
        Column({ space: 2 }) {
          Text('歌词释义对照')
            .fontSize(scaled(16, this.elderMode))
            .fontWeight(FontWeight.Medium)
            .fontColor(AppColors.TEXT_PRIMARY)
          Text('播放页歌词行下方显示普通话释义')
            .fontSize(scaled(12, this.elderMode))
            .fontColor(AppColors.TEXT_SECONDARY)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Toggle({ type: ToggleType.Switch, isOn: this.showMandarin })
          .selectedColor(AppColors.CITONG_RED)
          .onChange((on: boolean) => {
            UserDataStore.setShowMandarin(on);
          })
      }
      .width('100%')
      .padding(14)
      .backgroundColor(AppColors.CARD_BG)
      .borderRadius(14)
      .margin({ left: 16, right: 16, bottom: 12 })

      Row({ space: 0 }) {
        Text('收藏 (' + String(this.favoriteIds.length) + ')')
          .fontSize(scaled(14, this.elderMode))
          .fontWeight(this.segment === 0 ? FontWeight.Bold : FontWeight.Normal)
          .fontColor(this.segment === 0 ? '#FFFFFF' : AppColors.TEXT_PRIMARY)
          .backgroundColor(this.segment === 0 ? AppColors.CITONG_RED : 'transparent')
          .borderRadius(15)
          .padding({ left: 18, right: 18, top: 7, bottom: 7 })
          .onClick(() => {
            this.segment = 0;
          })
        Text('最近播放 (' + String(this.historyIds.length) + ')')
          .fontSize(scaled(14, this.elderMode))
          .fontWeight(this.segment === 1 ? FontWeight.Bold : FontWeight.Normal)
          .fontColor(this.segment === 1 ? '#FFFFFF' : AppColors.TEXT_PRIMARY)
          .backgroundColor(this.segment === 1 ? AppColors.CITONG_RED : 'transparent')
          .borderRadius(15)
          .padding({ left: 18, right: 18, top: 7, bottom: 7 })
          .onClick(() => {
            this.segment = 1;
          })
      }
      .backgroundColor(AppColors.DIVIDER)
      .borderRadius(18)
      .padding(3)
      .width('100%')
      .padding({ left: 16, right: 16, top: 3, bottom: 3 })
      .margin({ bottom: 10 })

      if (this.currentList().length === 0) {
        Column() {
          Text(this.segment === 0 ? '还没有收藏任何曲目' : '还没有播放记录')
            .fontSize(scaled(14, this.elderMode))
            .fontColor(AppColors.TEXT_SECONDARY)
          Text('去首页或曲库挑选一首曲目吧')
            .fontSize(scaled(12, this.elderMode))
            .fontColor(AppColors.TEXT_SECONDARY)
            .margin({ top: 6 })
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else {
        List({ space: 6 }) {
          ForEach(this.currentList(), (t: Track) => {
            ListItem() {
              TrackListItem({
                track: t,
                onPlay: (tt: Track) => {
                  PlayHelper.playAndOpen(tt, this.currentList());
                },
                onToggleFav: (id: string) => {
                  UserDataStore.toggleFavorite(id);
                }
              })
            }
          }, (t: Track) => this.segment + '_' + t.id)
        }
        .layoutWeight(1)
        .width('100%')
        .scrollBar(BarState.Auto)
        .padding({ left: 12, right: 12, bottom: 16 })
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(AppColors.WARM_BG)
  }
}