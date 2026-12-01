import { AbilityConstant, UIAbility, Want, common, BusinessError } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';
import { PlayerManager } from '../player/PlayerManager';
import { UserDataStore } from '../store/UserDataStore';

const TAG: string = 'CitongXuanGe';
const DOMAIN: number = 0x0000;

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    hilog.info(DOMAIN, TAG, '%{public}s', 'Ability onCreate');
  }

  onDestroy(): void {
    PlayerManager.getInstance().release();
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    windowStage.loadContent('pages/Index', (err: BusinessError) => {
      if (err.code) {
        hilog.error(DOMAIN, TAG, '%{public}s', 'loadContent failed: ' + JSON.stringify(err));
        return;
      }
      hilog.info(DOMAIN, TAG, '%{public}s', 'loadContent ok: pages/Index');
      // 页面加载完成后初始化播放器与用户数据（收藏 / 最近播放 / 倍速）
      PlayerManager.getInstance().init(this.context);
      UserDataStore.init(this.context)
        .then(() => {
          // P2：倍速档位持久化恢复（AppStorage 已由 UserDataStore.init 写回）
          const idx = AppStorage.get<number>('speedIdx');
          if (idx !== undefined) {
            PlayerManager.getInstance().restoreSpeedIdx(idx);
          }
        })
        .catch(() => {
          hilog.warn(DOMAIN, TAG, '%{public}s', 'UserDataStore init failed');
        });
    });
  }

  onWindowStageDestroy(): void {
    hilog.info(DOMAIN, TAG, '%{public}s', 'Ability onWindowStageDestroy');
  }

  onForeground(): void {
    hilog.info(DOMAIN, TAG, '%{public}s', 'Ability onForeground');
  }

  onBackground(): void {
    hilog.info(DOMAIN, TAG, '%{public}s', 'Ability onBackground');
  }
}