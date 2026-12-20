import { AbilityConstant, ConfigurationConstant, UIAbility, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';
import { appStore } from '../service/StateStore';

const DOMAIN = 0x0000;

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    this.context.getApplicationContext().setColorMode(ConfigurationConstant.ColorMode.COLOR_MODE_DARK);
    hilog.info(DOMAIN, 'qiyuan', '%{public}s', 'Ability onCreate');
  }

  onDestroy(): void {
    hilog.info(DOMAIN, 'qiyuan', '%{public}s', 'Ability onDestroy');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        hilog.error(DOMAIN, 'qiyuan', 'Failed to load content: %{public}s', JSON.stringify(err));
        return;
      }
      hilog.info(DOMAIN, 'qiyuan', 'Succeeded in loading content.');
    });

    try {
      const mainWindow: window.Window = windowStage.getMainWindowSync();
      mainWindow.setWindowLayoutFullScreen(false);
      mainWindow.setWindowSystemBarProperties({
        statusBarColor: '#0A1410',
        navigationBarColor: '#0A1410',
        statusBarContentColor: '#F0F7F2',
        navigationBarContentColor: '#F0F7F2'
      });
    } catch (err) {
      hilog.error(DOMAIN, 'qiyuan', 'Window config failed: %{public}s', JSON.stringify(err));
    }
  }

  onWindowStageDestroy(): void {
    hilog.info(DOMAIN, 'qiyuan', '%{public}s', 'Ability onWindowStageDestroy');
  }

  onForeground(): void {
    hilog.info(DOMAIN, 'qiyuan', '%{public}s', 'Ability onForeground');
  }

  onBackground(): void {
    appStore.persist();
    hilog.info(DOMAIN, 'qiyuan', '%{public}s', 'Ability onBackground');
  }
}

