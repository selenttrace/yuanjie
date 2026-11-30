import { HistoryEntry } from '../model/GameTypes';
import { dominantVoice, stanceLabel } from '../model/GameEngine';
import { C_GOLD, C_SUB, C_TEAL, C_TEXT } from '../common/Theme';

/**
 * 命运之树：玩家选择的路线分支可视化。
 * - 顶部两条核心倾向（守护人类 / 守护神树），用状态词展示，不暴露精确数值。
 * - 中部按幕次列出已走 / 未走的关键节点。
 * - 底部本局总结 + 最终抉择（后期解锁）。
 */
@Component
export struct FateMapView {
  @Prop stance: string = '';
  @Prop flags: string[] = [];
  @Prop history: HistoryEntry[] = [];
  @Prop protectCount: number = 0;
  @Prop humanity: number = 50;
  @Prop rootStability: number = 80;

  private hasFlag(flag: string): boolean {
    return this.flags.indexOf(flag) >= 0;
  }

  /** 在历史里按关键词找到一条决策文本，找不到返回空串 */
  private findDecision(keyword: string): string {
    for (let i = 0; i < this.history.length; i++) {
      const h: HistoryEntry = this.history[i];
      if (h.decision.indexOf(keyword) >= 0 || h.title.indexOf(keyword) >= 0) {
        return h.decision;
      }
    }
    return '';
  }

  private totalSacrifice(): number {
    let total: number = 0;
    for (let i = 0; i < this.history.length; i++) {
      if (this.history[i].populationDelta < 0) {
        total += -this.history[i].populationDelta;
      }
    }
    return total;
  }

  private humStatus(): string {
    if (this.humanity <= 20) {
      return '迷失';
    }
    if (this.humanity <= 40) {
      return '动摇';
    }
    if (this.humanity <= 60) {
      return '摇摆';
    }
    if (this.humanity <= 80) {
      return '坚定';
    }
    return '至诚';
  }

  private treeStatus(): string {
    if (this.rootStability <= 20) {
      return '濒危';
    }
    if (this.rootStability <= 40) {
      return '受损';
    }
    if (this.rootStability <= 60) {
      return '不稳';
    }
    if (this.rootStability <= 80) {
      return '稳定';
    }
    return '稳固';
  }

  @Builder
  tendencyRow(label: string, status: string, ratio: number, color: string) {
    Column({ space: 5 }) {
      Row() {
        Text(label)
          .fontSize(11)
          .fontColor(C_TEXT)
        Blank()
        Text(status)
          .fontSize(11)
          .fontColor(color)
      }
      .width('100%')

      Row() {
        Column()
          .width(`${ratio}%`)
          .height(4)
          .borderRadius(2)
          .backgroundColor(color)
      }
      .width('100%')
      .height(4)
      .borderRadius(2)
      .backgroundColor('#241C14')
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  fateRow(chapter: string, title: string, detail: string, done: boolean, locked: boolean) {
    Row({ space: 10 }) {
      Text(done ? '●' : (locked ? '○' : '◌'))
        .fontSize(12)
        .fontColor(done ? C_GOLD : '#4A4034')
        .width(14)
        .textAlign(TextAlign.Center)
      Column({ space: 3 }) {
        Row({ space: 6 }) {
          Text(chapter)
            .fontSize(9)
            .fontColor(C_SUB)
          Text(title)
            .fontSize(12)
            .fontWeight(FontWeight.Medium)
            .fontColor(done ? C_TEXT : '#8E8471')
        }
        .width('100%')

        Text(detail)
          .fontSize(10)
          .lineHeight(16)
          .width('100%')
          .fontColor(done ? '#B9AC97' : '#5B5348')
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .alignItems(VerticalAlign.Top)
    .padding({ top: 8, bottom: 8 })
    .border({ width: { bottom: 1 }, color: '#241C14' })
  }

  build() {
    Scroll() {
      Column({ space: 10 }) {
        Text('命运之树 · 你的选择正在改变这条时间线')
          .fontSize(10)
          .fontColor(C_SUB)
          .letterSpacing(1)
          .width('100%')

        Column({ space: 10 }) {
          this.tendencyRow('守护人类', this.humStatus(), this.humanity, C_GOLD)
          this.tendencyRow('守护神树', this.treeStatus(), this.rootStability, C_TEAL)
        }
        .width('100%')
        .padding(11)
        .borderRadius(8)
        .backgroundColor('#120E09')
        .border({ width: 1, color: '#2A2118' })

        this.fateRow('序章', '最初的问题',
          `你回答：${stanceLabel(this.stance)}`,
          this.stance.length > 0, false)

        this.fateRow('第一幕', '半仓粮',
          this.findDecision('半仓粮').length > 0 ? this.findDecision('半仓粮') : '未探索',
          this.findDecision('半仓粮').length > 0, false)

        this.fateRow('第二幕', '粮仓',
          this.findDecision('分粮').length > 0 ? this.findDecision('分粮') :
            (this.findDecision('守粮').length > 0 ? this.findDecision('守粮') : '未探索'),
          this.findDecision('分粮').length > 0 || this.findDecision('守粮').length > 0, false)

        this.fateRow('第二幕', '逃亡',
          this.findDecision('放走').length > 0 ? this.findDecision('放走') :
            (this.findDecision('抓回').length > 0 ? this.findDecision('抓回') : '未探索'),
          this.findDecision('放走').length > 0 || this.findDecision('抓回').length > 0, false)

        this.fateRow('第三幕', '地脉',
          this.hasFlag('protect_vein') ? '你封了矿，没有惊动地底的东西。' :
            (this.hasFlag('earth_broken') ? '你挖穿了地脉。树根开始失衡。' : '未探索'),
          this.hasFlag('protect_vein') || this.hasFlag('earth_broken'), false)

        this.fateRow('终局', '最终抉择',
          this.hasFlag('battle_hold') ? '你撑住了防线。' : '尚未解锁',
          this.hasFlag('battle_hold'), true)

        this.fateRow('结局', '砍倒神树，还是继续守护神树？',
          '待到打退怪物、保卫神树成功之后，你将面对这个问题。',
          false, true)

        Divider().color('#2A2118').margin({ top: 4 })

        Column({ space: 5 }) {
          Text('本局总结')
            .fontSize(10)
            .fontColor(C_GOLD)
            .letterSpacing(1)
            .width('100%')
          Text(`保人的抉择：${this.protectCount} 次`)
            .fontSize(10)
            .fontColor('#B9AC97')
            .width('100%')
          Text(`付出的人口：${this.totalSacrifice()} 人`)
            .fontSize(10)
            .fontColor('#B9AC97')
            .width('100%')
          Text(`最常出现的声音：${dominantVoice(this.history).length > 0 ? dominantVoice(this.history) : '尚无记录'}`)
            .fontSize(10)
            .fontColor('#B9AC97')
            .width('100%')
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
        .padding(11)
        .borderRadius(8)
        .backgroundColor('#120E09')
        .border({ width: 1, color: '#2A2118' })
      }
      .width('100%')
    }
    .layoutWeight(1)
    .scrollBar(BarState.Off)
    .width('100%')
  }
}
