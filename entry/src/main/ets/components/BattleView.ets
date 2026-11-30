import { BattleResult } from '../model/GameTypes';
import { C_CARD, C_EMBER, C_EMBER_TEXT, C_GOLD, C_GOLD_LIGHT, C_LINE, C_SUB, C_TEAL, C_TEXT } from '../common/Theme';

/**
 * 树神防线：8 回合的回合制倒计时战斗。
 * 玩家无法击杀 BOSS，只能亲自牵制、加固树根、集中火力或救援伤员；
 * 根基稳定度每回合自然下滑，注定守不到最后。
 */
@Component
export struct BattleView {
  @Prop initialStability: number = 100;
  onFinish: (result: BattleResult) => void = () => {
  };

  @State turn: number = 0;
  @State stability: number = 100;
  @State defense: number = 60;
  @State charge: number = 0;
  @State treeHp: number = 100;
  @State resDelta: number = 0;
  @State popDelta: number = 0;
  @State logs: string[] = [];
  @State finished: boolean = false;
  @State held: boolean = false;
  /** 横屏时左侧状态/记录、右侧操作分两栏 */
  @State wide: boolean = false;

  aboutToAppear(): void {
    this.turn = 0;
    this.stability = this.clampValue(this.initialStability);
    this.defense = 60;
    this.charge = 0;
    this.treeHp = 100;
    this.resDelta = 0;
    this.popDelta = 0;
    this.finished = false;
    this.held = false;
    this.logs = ['三路敌军压上。你把弓弦拉到了极限。'];
  }

  private clampValue(value: number): number {
    if (!Number.isFinite(value)) {
      return 0;
    }
    if (value < 0) {
      return 0;
    }
    if (value > 100) {
      return 100;
    }
    return Math.round(value);
  }

  private pushLog(text: string): void {
    const next: string[] = this.logs.slice();
    next.push(text);
    if (next.length > 5) {
      next.splice(0, next.length - 5);
    }
    this.logs = next;
  }

  private signed(value: number): string {
    if (value > 0) {
      return `+${value}`;
    }
    if (value === 0) {
      return '±0';
    }
    return `${value}`;
  }

  private act(kind: string): void {
    if (this.finished) {
      return;
    }
    this.turn = this.turn + 1;
    this.stability = this.clampValue(this.stability - 4);

    if (kind === 'boss') {
      this.stability = this.clampValue(this.stability - 6);
      this.defense = this.clampValue(this.defense - 4);
      this.charge = 0;
      this.pushLog(`第${this.turn}回合：你击中红点，锯斧在半空顿住。`);
    } else if (kind === 'root') {
      this.stability = this.clampValue(this.stability + 10);
      this.defense = this.clampValue(this.defense - 10);
      this.popDelta = this.popDelta - 1;
      this.charge = this.charge + 35;
      this.pushLog(`第${this.turn}回合：抽人加固树根，根基稳了一点，外围被撕开一道口子。`);
    } else if (kind === 'rescue') {
      this.stability = this.clampValue(this.stability - 2);
      this.defense = this.clampValue(this.defense - 4);
      this.resDelta = this.resDelta - 4;
      this.popDelta = this.popDelta + 2;
      this.charge = this.charge + 35;
      this.pushLog(`第${this.turn}回合：救回两名伤员，防线压力却更大了。`);
    } else {
      this.defense = this.clampValue(this.defense + 18);
      this.stability = this.clampValue(this.stability - 3);
      this.resDelta = this.resDelta - 2;
      this.charge = this.charge + 35;
      this.pushLog(`第${this.turn}回合：集中火力，箭雨暂时压住了小兵。`);
    }

    if (this.charge >= 100) {
      this.treeHp = this.clampValue(this.treeHp - 25);
      this.defense = this.clampValue(this.defense - 12);
      this.charge = 0;
      this.pushLog('锯斧砍进树干，树神发出一声很低的呻吟。');
    }

    if (this.turn >= 8 || this.stability <= 0 || this.defense <= 0 || this.treeHp <= 0) {
      this.finished = true;
      this.held = this.treeHp >= 50 && this.defense >= 25;
      if (this.held) {
        this.pushLog('防线没有崩。可地底那一声断裂，还是来了。');
      } else {
        this.pushLog('防线被压穿了。剩下的敌人从缺口涌进来。');
      }
    }
  }

  private result(): BattleResult {
    const result = new BattleResult();
    result.held = this.held;
    result.resourceDelta = this.resDelta;
    result.populationDelta = this.popDelta;
    result.stability = this.stability;
    result.defense = this.defense;
    result.treeHp = this.treeHp;
    return result;
  }

  build() {
    Column() {
      Row() {
        Column({ space: 3 }) {
          Text('终局 ｜ 保卫树神')
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor(C_TEXT)
            .letterSpacing(1)
          Text('拖住它。树不会赢，你们也不会。')
            .fontSize(10)
            .fontColor(C_SUB)
        }
        .alignItems(HorizontalAlign.Start)

        Blank()

        Text(`回合 ${this.turn} / 8`)
          .fontSize(12)
          .fontColor(C_GOLD)
          .padding({ left: 10, right: 10, top: 4, bottom: 4 })
          .borderRadius(10)
          .border({ width: 1, color: C_LINE })
      }
      .width('100%')
      .padding({ left: 18, right: 18, top: 12, bottom: 10 })

      if (this.wide) {
        Row({ space: 14 }) {
          Column({ space: 12 }) {
            this.statusPanel()
            this.logPanel()
          }
          .layoutWeight(1)
          .height('100%')

          Scroll() {
            Column({ space: 12 }) {
              this.actionPanel()
            }
            .width('100%')
            .padding({ bottom: 24 })
          }
          .layoutWeight(1)
          .height('100%')
          .scrollBar(BarState.Off)
        }
        .width('100%')
        .layoutWeight(1)
        .padding({ left: 18, right: 18, top: 4, bottom: 16 })
      } else {
        Scroll() {
          Column({ space: 12 }) {
            this.statusPanel()
            this.logPanel()
            this.actionPanel()
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 6, bottom: 30 })
        }
        .layoutWeight(1)
        .scrollBar(BarState.Off)
        .width('100%')
      }
    }
    .width('100%')
    .height('100%')
    .onAreaChange((oldValue: Area, newValue: Area) => {
      const w: number = Number(newValue.width);
      const h: number = Number(newValue.height);
      if (w > 0 && h > 0) {
        this.wide = w > h;
      }
    })
  }

  @Builder
  statusPanel() {
    Column({ space: 10 }) {
      // 神树生命大条（战斗焦点，生命低于一半时转红）
      Column({ space: 5 }) {
        Row() {
          Text('神 树')
            .fontSize(12)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.treeHp < 50 ? C_EMBER_TEXT : C_GOLD)
            .letterSpacing(1)
          Blank()
          Text(`${this.treeHp} / 100`)
            .fontSize(13)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.treeHp < 50 ? C_EMBER_TEXT : C_GOLD)
        }
        .width('100%')

        Stack({ alignContent: Alignment.Start }) {
          Row()
            .width('100%')
            .height(10)
            .borderRadius(5)
            .backgroundColor('#221B13')
          Row()
            .width(`${this.clampValue(this.treeHp)}%`)
            .height(10)
            .borderRadius(5)
            .backgroundColor(this.treeHp < 50 ? C_EMBER : C_GOLD)
            .animation({ duration: 400, curve: Curve.EaseOut })
        }
        .width('100%')
        .height(10)
      }
      .width('100%')

      this.statRow('根基稳定', this.stability, this.stability <= 20 ? C_EMBER_TEXT : C_TEAL)
      this.statRow('三路防线', this.defense, this.defense <= 25 ? C_EMBER : C_EMBER_TEXT)
      this.statRow('BOSS 蓄力', this.charge, this.charge >= 75 ? C_EMBER_TEXT : '#A9705C')

      if (this.charge >= 75) {
        Text('⚠ 锯斧即将落下，下一击会重创神树')
          .fontSize(10)
          .fontColor(C_EMBER_TEXT)
          .width('100%')
      }
    }
    .width('100%')
    .padding(16)
    .borderRadius(10)
    .backgroundColor(C_CARD)
    .border({ width: 1, color: this.treeHp < 50 ? '#5A3328' : C_LINE })
  }

  @Builder
  logPanel() {
    Column({ space: 6 }) {
      Text('战场记录')
        .fontSize(10)
        .fontColor(C_SUB)
        .letterSpacing(1)
        .width('100%')
      ForEach(this.logs, (line: string, index: number) => {
        Text(line)
          .fontSize(11)
          .fontColor(index === this.logs.length - 1 ? C_GOLD_LIGHT : '#A79C8B')
          .lineHeight(17)
          .width('100%')
      }, (line: string, index: number) => `${index}_${line}`)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding(14)
    .borderRadius(10)
    .backgroundColor('#0D0A07')
    .border({ width: 1, color: '#2A2118' })
  }

  @Builder
  actionPanel() {
    if (this.finished) {
      this.resultCard()
    } else {
      Column({ space: 10 }) {
        this.actionButton('牵制 BOSS', '命中红点，清空蓄力；稳定度继续下滑', 'boss', C_GOLD)
        this.actionButton('加固树根', '稳定度 +10，防线 −10，牺牲 1 人口', 'root', C_TEAL)
        this.actionButton('集中火力', '防线 +18，稳定度 −3，消耗 2 根基', 'line', C_EMBER_TEXT)
        this.actionButton('救援伤员', '人口 +2，根基 −4，防线 −4', 'rescue', '#C9A16A')

        Text('每回合根基稳定度都会自然下降。你只能决定它掉得多快。')
          .fontSize(10)
          .fontColor('#8E8471')
          .textAlign(TextAlign.Center)
          .width('100%')
          .padding({ top: 2 })
      }
      .width('100%')
    }
  }

  @Builder
  statRow(label: string, value: number, color: string) {
    Column({ space: 5 }) {
      Row() {
        Text(label)
          .fontSize(11)
          .fontColor(C_SUB)
        Blank()
        Text(`${value}`)
          .fontSize(13)
          .fontWeight(FontWeight.Bold)
          .fontColor(color)
      }
      .width('100%')

      Stack({ alignContent: Alignment.Start }) {
        Row()
          .width('100%')
          .height(4)
          .borderRadius(2)
          .backgroundColor('#221B13')
        Row()
          .width(`${this.clampValue(value)}%`)
          .height(4)
          .borderRadius(2)
          .backgroundColor(color)
          .animation({ duration: 360, curve: Curve.EaseOut })
      }
      .width('100%')
      .height(4)
    }
    .width('100%')
  }

  @Builder
  actionButton(title: string, desc: string, kind: string, accent: string) {
    Column({ space: 3 }) {
      Text(title)
        .fontSize(14)
        .fontColor(C_TEXT)
        .letterSpacing(1)
      Text(desc)
        .fontSize(10)
        .fontColor(C_SUB)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding({ left: 14, right: 14, top: 12, bottom: 12 })
    .borderRadius(8)
    .backgroundColor('#E615110C')
    .border({ width: 1, color: '#3A2E22' })
    .hoverEffect(HoverEffect.Highlight)
    .onClick(() => {
      this.act(kind);
    })
  }

  @Builder
  resultCard() {
    Column({ space: 10 }) {
      Text(this.held ? '防线撑住了' : '防线崩溃')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.held ? C_GOLD_LIGHT : C_EMBER_TEXT)
        .width('100%')

      Text(this.held
        ? '三路敌军被你们硬生生挡在树下。所有人都以为，接下来只要等天亮。'
        : '缺口一旦打开，就再也补不上了。剩下的敌人像水一样漫进来。')
        .fontSize(12)
        .fontColor(C_TEXT)
        .lineHeight(20)
        .width('100%')

      Divider().color(C_LINE)

      Row() {
        Text('根基变化')
          .fontSize(10)
          .fontColor(C_SUB)
        Blank()
        Text(this.signed(this.resDelta))
          .fontSize(12)
          .fontColor(this.resDelta < 0 ? C_EMBER_TEXT : C_TEAL)
      }
      .width('100%')

      Row() {
        Text('人口变化')
          .fontSize(10)
          .fontColor(C_SUB)
        Blank()
        Text(this.signed(this.popDelta))
          .fontSize(12)
          .fontColor(this.popDelta < 0 ? C_EMBER_TEXT : C_TEAL)
      }
      .width('100%')

      Button('走向树倒 →')
        .fontSize(13)
        .fontColor('#17110A')
        .backgroundColor(C_GOLD)
        .borderRadius(8)
        .height(44)
        .width('100%')
        .margin({ top: 6 })
        .onClick(() => {
          this.onFinish(this.result());
        })
    }
    .width('100%')
    .padding(16)
    .borderRadius(10)
    .backgroundColor('#17110B')
    .border({ width: 1, color: this.held ? C_GOLD : C_EMBER })
  }
}
