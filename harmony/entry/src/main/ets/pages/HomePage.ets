import { common } from '@kit.AbilityKit';
import { Track } from '../model/TrackModels';
import { TrackRepository } from '../data/TrackRepository';
import { TrackListItem } from '../components/TrackListItem';
import { PlayHelper } from '../common/PlayHelper';
import { UserDataStore } from '../store/UserDataStore';
import { AppColors } from '../common/AppColors';
import { scaled } from '../common/AppFont';

/**
 * 首页：每日一曲卡片（按日期轮换）+ 今日推荐列表。
 * P1-H4：全页字号接入长辈模式缩放（scaled），随 elderMode 开关自动重渲染。
 */
@Component
export struct HomePage {
  @State tracks: Track[] = [];
  @State daily: Track | null = null;
  @State recommends: Track[] = [];
  @State loaded: boolean = false;
  @State loadFailed: boolean = false;
  @StorageProp('elderMode') elderMode: boolean = false;

  aboutToAppear(): void {
    this.loadData();
  }

  private async loadData(): Promise<void> {
    try {
      const ctx = getContext(this) as common.UIAbilityContext;
      const list = await TrackRepository.loadTracks(ctx);
      this.tracks = list;
      this.loaded = true;
      if (list.length > 0) {
        // P2：每日一曲候选集与 Android 端对齐（南音门类内按日期轮换）
        const nanyin = list.filter((t: Track) => t.type.startsWith('nanyin'));
        const pool = nanyin.length > 0 ? nanyin : list;
        const dayIdx = Math.floor(Date.now() / 86400000) % pool.length;
        this.daily = pool[dayIdx];
        const rec: Track[] = [];
        const step = Math.max(1, Math.floor(list.length / 10));
        for (let i = 0; i < list.length && rec.length < 10; i += step) {
          rec.push(list[i]);
        }
        this.recommends = rec;
      }
    } catch (err) {
      this.loadFailed = true;
    }
  }

  build() {
    Column() {
      Column({ space: 4 }) {
        Text('刺桐弦歌')
          .fontSize(scaled(26, this.elderMode))
          .fontWeight(FontWeight.Bold)
          .fontColor(AppColors.CITONG_RED)
        Text('闽南语歌曲 · 南音传承')
          .fontSize(scaled(13, this.elderMode))
          .fontColor(AppColors.TEXT_SECONDARY)
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
      .padding({ left: 20, right: 20, top: 16, bottom: 8 })

      Scroll() {
        Column({ space: 12 }) {
          if (this.daily !== null) {
            Column({ space: 8 }) {
              Row() {
                Text('每日一曲')
                  .fontSize(scaled(13, this.elderMode))
                  .fontColor('#FFFFFF')
                  .opacity(0.9)
                Blank()
                Text(this.daily.type)
                  .fontSize(scaled(12, this.elderMode))
                  .fontColor('#FFFFFF')
                  .opacity(0.85)
                  .border({ width: 1, color: '#FFFFFF' })
                  .borderRadius(10)
                  .padding({ left: 8, right: 8, top: 2, bottom: 2 })
              }
              .width('100%')

              Text(this.daily.titleZh)
                .fontSize(scaled(24, this.elderMode))
                .fontWeight(FontWeight.Bold)
                .fontColor('#FFFFFF')
              Text(this.daily.titlePinyin)
                .fontSize(scaled(13, this.elderMode))
                .fontColor('#FFFFFF')
                .opacity(0.85)
              Text(this.daily.artist + ' · ' + this.daily.album)
                .fontSize(scaled(13, this.elderMode))
                .fontColor('#FFFFFF')
                .opacity(0.9)
              if (this.daily.description.length > 0) {
                Text(this.daily.description)
                  .fontSize(scaled(12, this.elderMode))
                  .fontColor('#FFFFFF')
                  .opacity(0.8)
                  .maxLines(2)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
              }
              Button('立即聆听')
                .backgroundColor('#FFFFFF')
                .fontColor(AppColors.CITONG_RED)
                .fontSize(scaled(15, this.elderMode))
                .fontWeight(FontWeight.Medium)
                .borderRadius(20)
                .padding({ left: 24, right: 24, top: 8, bottom: 8 })
                .margin({ top: 6 })
            }
            .width('100%')
            .alignItems(HorizontalAlign.Start)
            .padding(20)
            .borderRadius(18)
            .linearGradient({
              angle: 135,
              colors: [[AppColors.CITONG_RED, 0.0], [AppColors.HAI_SI_BLUE, 1.0]]
            })
            .onClick(() => {
              const t = this.daily;
              if (t !== null) {
                PlayHelper.playAndOpen(t, this.tracks);
              }
            })
          }

          Text('今日推荐')
            .fontSize(scaled(17, this.elderMode))
            .fontWeight(FontWeight.Bold)
            .fontColor(AppColors.TEXT_PRIMARY)
            .width('100%')
            .padding({ left: 4, top: 4 })

          if (this.loadFailed) {
            Text('数据尚未就绪：请将 tracks.json 与音频文件拷贝至 entry/src/main/resources/rawfile/ 后重新构建安装。')
              .fontSize(scaled(13, this.elderMode))
              .fontColor(AppColors.TEXT_SECONDARY)
              .width('100%')
              .padding(16)
          } else if (this.loaded && this.tracks.length === 0) {
            Text('暂无曲目数据')
              .fontSize(scaled(13, this.elderMode))
              .fontColor(AppColors.TEXT_SECONDARY)
              .width('100%')
              .padding(16)
          }

          ForEach(this.recommends, (t: Track) => {
            TrackListItem({
              track: t,
              onPlay: (tt: Track) => {
                PlayHelper.playAndOpen(tt, this.tracks);
              },
              onToggleFav: (id: string) => {
                UserDataStore.toggleFavorite(id);
              }
            })
          }, (t: Track) => t.id)
        }
        .width('100%')
        .padding({ left: 16, right: 16, bottom: 24 })
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .align(Alignment.Top)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(AppColors.WARM_BG)
  }
}