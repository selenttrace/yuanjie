import { C_CARD, C_GOLD, C_GOLD_LIGHT, C_LINE, C_SUB, C_TEXT } from '../common/Theme';

/**
 * 主菜单：开始 / 继续 / 档案 / 设置。
 * 竖屏为纵向布局，横屏改为左品牌、右菜单，避免按钮被挤出屏幕。
 */
@Component
export struct HomeView {
  @Prop wide: boolean = false;
  @Prop saveAvailable: boolean = false;
  @Prop saveSummary: string = '';
  onNew: () => void = () => {
  };
  onContinue: () => void = () => {
  };
  onArchive: () => void = () => {
  };
  onSettings: () => void = () => {
  };

  build() {
    Scroll() {
      if (this.wide) {
        this.wideHome()
      } else {
        this.portraitHome()
      }
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
    .align(Alignment.Top)
  }

  @Builder
  homeMark(size: number, glyph: number) {
    Stack() {
      Column()
        .width(size)
        .height(size)
        .borderRadius(size / 2)
        .border({ width: 1, color: C_LINE })
      Column()
        .width(size * 0.75)
        .height(size * 0.75)
        .borderRadius(size * 0.375)
        .border({ width: 1, color: C_GOLD })
      Text('树')
        .fontSize(glyph)
        .fontWeight(FontWeight.Bold)
        .fontColor(C_GOLD_LIGHT)
    }
    .width(size)
    .height(size)
  }

  @Builder
  portraitHome() {
    Column() {
      this.homeMark(118, 40)

      Text('守护大树')
        .fontSize(26)
        .fontWeight(FontWeight.Bold)
        .fontColor(C_TEXT)
        .letterSpacing(2)
        .margin({ top: 22 })

      Text('文明生存 · 抉择推演')
        .fontSize(11)
        .fontColor(C_SUB)
        .letterSpacing(1)
        .margin({ top: 8 })

      Row({ space: 8 }) {
        Divider().color(C_LINE).layoutWeight(1)
        Text('◆')
          .fontSize(9)
          .fontColor(C_GOLD)
        Divider().color(C_LINE).layoutWeight(1)
      }
      .width('70%')
      .margin({ top: 20, bottom: 26 })

      Column({ space: 12 }) {
        this.menuButton('开始新的实验', '从那份问卷重新开始', true, true, false, this.onNew)
        this.menuButton('继续实验', this.saveAvailable ? this.saveSummary : '暂无存档', this.saveAvailable, false,
          false, this.onContinue)
        this.menuButton('实验档案', '决策轨迹 · 系统日志 · 角色状态', true, false, false, this.onArchive)
        this.menuButton('设置', '存档管理与版本信息', true, false, false, this.onSettings)
      }
      .width('100%')
      .padding({ left: 8, right: 8 })

      Text('树必定倒塌。幻境观测的是树倒之后，你还剩下什么。')
        .fontSize(10)
        .fontColor('#8E8471')
        .textAlign(TextAlign.Center)
        .lineHeight(16)
        .padding({ top: 24, bottom: 6 })
    }
    .width('100%')
    .constraintSize({ maxWidth: 720 })
    .padding({ left: 24, right: 24, top: 30, bottom: 18 })
  }

  @Builder
  wideHome() {
    Row({ space: 32 }) {
      Column({ space: 8 }) {
        this.homeMark(92, 30)

        Text('守护大树')
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .fontColor(C_TEXT)
          .letterSpacing(2)
          .margin({ top: 6 })

        Text('文明生存 · 抉择推演')
          .fontSize(10)
          .fontColor(C_SUB)
          .letterSpacing(1)

        Row({ space: 8 }) {
          Divider().color(C_LINE).layoutWeight(1)
          Text('◆')
            .fontSize(8)
            .fontColor(C_GOLD)
          Divider().color(C_LINE).layoutWeight(1)
        }
        .width('100%')
        .margin({ top: 10 })

        Text('树必定倒塌。幻境观测的是树倒之后，你还剩下什么。')
          .fontSize(9)
          .fontColor('#8E8471')
          .lineHeight(15)
          .margin({ top: 2 })
      }
      .width('42%')
      .alignItems(HorizontalAlign.Start)

      Column({ space: 8 }) {
        this.menuButton('开始新的实验', '从那份问卷重新开始', true, true, true, this.onNew)
        this.menuButton('继续实验', this.saveAvailable ? this.saveSummary : '暂无存档', this.saveAvailable, false,
          true, this.onContinue)
        this.menuButton('实验档案', '决策轨迹 · 系统日志 · 角色状态', true, false, true, this.onArchive)
        this.menuButton('设置', '存档管理与版本信息', true, false, true, this.onSettings)
      }
      .layoutWeight(1)
    }
    .width('100%')
    .constraintSize({ maxWidth: 720 })
    .padding({ left: 24, right: 24, top: 16, bottom: 12 })
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  menuButton(title: string, sub: string, enabled: boolean, primary: boolean, compact: boolean, action: () => void) {
    Column({ space: compact ? 2 : 4 }) {
      Text(title)
        .fontSize(compact ? 14 : 15)
        .fontWeight(FontWeight.Medium)
        .fontColor(primary ? '#17110A' : (enabled ? C_TEXT : '#5B5348'))
        .letterSpacing(1)
      Text(sub)
        .fontSize(compact ? 9 : 10)
        .fontColor(primary ? '#4A3A1C' : (enabled ? C_SUB : '#4A443B'))
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding({
      left: 18,
      right: 18,
      top: compact ? 9 : 14,
      bottom: compact ? 9 : 14
    })
    .borderRadius(6)
    .backgroundColor(primary ? C_GOLD : (enabled ? C_CARD : '#66110E09'))
    .border({ width: 1, color: primary ? C_GOLD_LIGHT : (enabled ? C_LINE : '#33291F') })
    .opacity(enabled ? 1 : 0.6)
    .onClick(() => {
      if (enabled) {
        action();
      }
    })
  }
}
