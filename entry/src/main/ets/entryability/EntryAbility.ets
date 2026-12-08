import { AbilityConstant, UIAbility, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';

const DOMAIN: number = 0x0001;
const TAG: string = 'YuanMuAbility';

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    hilog.info(DOMAIN, TAG, 'Ability onCreate');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    // 加载内容前先锁定横屏，避免启动瞬间出现竖屏
    this.tryLockLandscape(windowStage);
    windowStage.loadContent('pages/Index', (err: BusinessError) => {
      if (err.code) {
        hilog.error(DOMAIN, TAG, 'Failed to load the content. Cause: %{public}s', JSON.stringify(err));
        return;
      }
      hilog.info(DOMAIN, TAG, 'Succeeded in loading the content.');
      this.applyImmersiveWindow(windowStage);
    });
  }

  /** 加载内容前尽早锁定横屏（与 applyImmersiveWindow 形成双保险） */
  private tryLockLandscape(windowStage: window.WindowStage): void {
    try {
      const mainWindow: window.Window = windowStage.getMainWindowSync();
      mainWindow.setPreferredOrientation(window.Orientation.LANDSCAPE).catch((e: BusinessError) => {
        hilog.warn(DOMAIN, TAG, 'Early landscape lock failed: %{public}s', JSON.stringify(e));
      });
    } catch (e) {
      hilog.warn(DOMAIN, TAG, 'Early landscape lock skipped: %{public}s', JSON.stringify(e));
    }
  }

  private applyImmersiveWindow(windowStage: window.WindowStage): void {
    try {
      const mainWindow: window.Window = windowStage.getMainWindowSync();
      mainWindow.setWindowBackgroundColor('#06060A');
      mainWindow.setPreferredOrientation(window.Orientation.LANDSCAPE).catch((e: BusinessError) => {
        hilog.warn(DOMAIN, TAG, 'Set landscape orientation failed: %{public}s', JSON.stringify(e));
      });
      mainWindow.setWindowSystemBarProperties({
        statusBarColor: '#06060A',
        statusBarContentColor: '#C9D6E8',
        isStatusBarLightIcon: true,
        navigationBarColor: '#06060A',
        navigationBarContentColor: '#C9D6E8',
        isNavigationBarLightIcon: true
      });
    } catch (e) {
      hilog.warn(DOMAIN, TAG, 'Immersive window config skipped: %{public}s', JSON.stringify(e));
    }
  }

  onDestroy(): void {
    hilog.info(DOMAIN, TAG, 'Ability onDestroy');
  }
}
