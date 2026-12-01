import { common } from '@kit.AbilityKit';
import { Track } from '../model/TrackModels';
import { TrackRepository } from '../data/TrackRepository';
import { TrackListItem } from '../components/TrackListItem';
import { PlayHelper } from '../common/PlayHelper';
import { UserDataStore } from '../store/UserDataStore';
import { AppColors } from '../common/AppColors';
import { scaled } from '../common/AppFont';

/**
 * 曲库页：门类分类 chips（横向滑动）+ 曲目列表（按门类过滤）。
 * 筛选 chip 显示中文标签，内部用与数据一致的英文 code 比较（对齐 Android 端 TrackTypes）。
 * 南音门类（指/谱/曲）下提供二级筛选：管门 / 滚门 / 撩拍（H6）。
 */
const ALL_CODE: string = 'all';
const TYPE_CODES: string[] = ['nanyin_zhi', 'nanyin_pu', 'nanyin_qu', 'pop', 'oldie', 'opera', 'folk'];
const TYPE_LABELS: string[] = ['南音·指', '南音·谱', '南音·曲', '闽南语流行', '闽南语老歌', '戏曲选段', '歌谣童谣'];
const SUB_CODES: string[] = ['all', 'guanmen', 'gunmen', 'liaopai'];
const SUB_LABELS: string[] = ['全部', '管门', '滚门', '撩拍'];

@Component
export struct LibraryPage {
  @State tracks: Track[] = [];
  @State selected: string = ALL_CODE;
  @State subSelected: string = 'all';
  @State loaded: boolean = false;
  @State loadFailed: boolean = false;
  @StorageProp('elderMode') elderMode: boolean = false;

  aboutToAppear(): void {
    this.loadData();
  }

  private async loadData(): Promise<void> {
    try {
      const ctx = getContext(this) as common.UIAbilityContext;
      this.tracks = await TrackRepository.loadTracks(ctx);
      this.loaded = true;
    } catch (err) {
      this.loadFailed = true;
    }
  }

  private labelOf(code: string): string {
    if (code === ALL_CODE) {
      return '全部';
    }
    const i = TYPE_CODES.indexOf(code);
    return i >= 0 ? TYPE_LABELS[i] : code;
  }

  private subLabelOf(code: string): string {
    const i = SUB_CODES.indexOf(code);
    return i >= 0 ? SUB_LABELS[i] : code;
  }

  private showSubFilter(): boolean {
    return this.selected === 'nanyin_zhi' || this.selected === 'nanyin_pu' || this.selected === 'nanyin_qu';
  }

  private filtered(): Track[] {
    let base: Track[] = this.tracks;
    if (this.selected !== ALL_CODE) {
      const byType: Track[] = [];
      for (const t of base) {
        if (t.type === this.selected) {
          byType.push(t);
        }
      }
      base = byType;
    }
    if (this.showSubFilter() && this.subSelected !== 'all') {
      const bySub: Track[] = [];
      for (const t of base) {
        if (this.subSelected === 'guanmen' && t.guanmen !== '') {
          bySub.push(t);
        } else if (this.subSelected === 'gunmen' && t.gunmen !== '') {
          bySub.push(t);
        } else if (this.subSelected === 'liaopai' && t.liaopai !== '') {
          bySub.push(t);
        }
      }
      base = bySub;
    }
    return base;
  }

  build() {
    Column() {
      Text('曲库')
        .fontSize(scaled(26, this.elderMode))
        .fontWeight(FontWeight.Bold)
        .fontColor(AppColors.CITONG_RED)
        .width('100%')
        .padding({ left: 20, top: 16, bottom: 8 })

      Scroll() {
        Row({ space: 8 }) {
          ForEach([ALL_CODE].concat(TYPE_CODES), (c: string) => {
              Text(this.labelOf(c))
                .fontSize(scaled(14, this.elderMode))
                .fontColor(this.selected === c ? '#FFFFFF' : AppColors.TEXT_PRIMARY)
                .backgroundColor(this.selected === c ? AppColors.CITONG_RED : AppColors.CARD_BG)
                .borderRadius(16)
                .padding({ left: 14, right: 14, top: 6, bottom: 6 })
                .border({
                  width: 1,
                  color: this.selected === c ? AppColors.CITONG_RED : AppColors.CHIP_BORDER
                })
                .onClick(() => {
                  this.selected = c;
                  this.subSelected = 'all'; // 切换一级门类时重置二级筛选
                })
            }, (c: string) => c)
        }
        .padding({ left: 16, right: 16 })
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .width('100%')
      .padding({ bottom: 8 })

      // H6：南音门类下的二级筛选（管门 / 滚门 / 撩拍）
      if (this.showSubFilter()) {
        Scroll() {
          Row({ space: 8 }) {
            ForEach(SUB_CODES, (c: string) => {
              Text(this.subLabelOf(c))
                .fontSize(scaled(13, this.elderMode))
                .fontColor(this.subSelected === c ? '#FFFFFF' : AppColors.TEXT_SECONDARY)
                .backgroundColor(this.subSelected === c ? AppColors.HAI_SI_BLUE : AppColors.CARD_BG)
                .borderRadius(14)
                .padding({ left: 12, right: 12, top: 5, bottom: 5 })
                .border({
                  width: 1,
                  color: this.subSelected === c ? AppColors.HAI_SI_BLUE : AppColors.CHIP_BORDER
                })
                .onClick(() => {
                  this.subSelected = c;
                })
            }, (c: string) => c)
          }
          .padding({ left: 16, right: 16 })
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
        .width('100%')
        .padding({ bottom: 6 })
      }

      if (this.loadFailed) {
        Column() {
          Text('数据尚未就绪')
            .fontSize(scaled(16, this.elderMode))
            .fontColor(AppColors.TEXT_PRIMARY)
          Text('请将 tracks.json 拷贝至 entry/src/main/resources/rawfile/ 后重新构建安装。')
            .fontSize(scaled(13, this.elderMode))
            .fontColor(AppColors.TEXT_SECONDARY)
            .margin({ top: 8 })
        }
        .width('100%')
        .padding(24)
        .layoutWeight(1)
      } else if (this.filtered().length === 0) {
        Column() {
          Text(this.loaded ? '该门类暂无曲目' : '正在加载曲库…')
            .fontSize(scaled(14, this.elderMode))
            .fontColor(AppColors.TEXT_SECONDARY)
        }
        .width('100%')
        .padding(24)
        .layoutWeight(1)
      } else {
        List({ space: 6 }) {
          ForEach(this.filtered(), (t: Track) => {
            ListItem() {
              TrackListItem({
                track: t,
                onPlay: (tt: Track) => {
                  PlayHelper.playAndOpen(tt, this.filtered());
                },
                onToggleFav: (id: string) => {
                  UserDataStore.toggleFavorite(id);
                }
              })
            }
          }, (t: Track) => this.selected + '_' + this.subSelected + '_' + t.id)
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