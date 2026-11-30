import { relStatus } from '../model/GameEngine';
import { C_EMBER_TEXT, C_GOLD_LIGHT, C_LINE, C_SUB, C_SYS, C_TEAL, C_TEXT } from '../common/Theme';

/**
 * 人物档案：老木匠 / 小女孩 / 年轻士兵。
 * 只显示关系状态词与关键事件，不暴露精确好感数值。
 */
@Component
export struct CharacterArchiveView {
  @Prop relCarpenter: number = 50;
  @Prop relGirl: number = 50;
  @Prop relSoldier: number = 50;
  @Prop flags: string[] = [];
  @Prop protectCount: number = 0;

  private hasFlag(flag: string): boolean {
    return this.flags.indexOf(flag) >= 0;
  }

  private relColor(value: number): string {
    if (value <= 20) {
      return C_SYS;
    }
    if (value <= 40) {
      return C_EMBER_TEXT;
    }
    if (value <= 60) {
      return C_SUB;
    }
    if (value <= 80) {
      return C_TEAL;
    }
    return C_GOLD_LIGHT;
  }

  /** 人物关键事件：从已有 Flag 与保护次数派生，不新增存储 */
  private charEvents(who: string): string[] {
    const out: string[] = [];
    if (who === 'carpenter') {
      if (this.hasFlag('closed_granary')) {
        out.push('那年冬天，你把粮仓关上了。他没有说话。');
      }
      if (this.hasFlag('names')) {
        out.push('他看着你把名字一个一个写进本子。');
      }
      if (this.hasFlag('protect_vein')) {
        out.push('矿封了。他朝你点了一下头。');
      }
      if (this.hasFlag('earth_broken')) {
        out.push('矿洞挖穿那天，他转过身去。');
      }
    } else if (who === 'girl') {
      if (this.hasFlag('closed_granary')) {
        out.push('那个冬天，她排在队伍最末。');
      }
      if (this.hasFlag('hunted')) {
        out.push('被抓回来以后，她不再主动靠近你。');
      }
      if (this.hasFlag('names')) {
        out.push('她在木牌前站了很久。');
      }
      if (this.protectCount >= 2) {
        out.push('后来她开始在你说话时抬头看你。');
      }
    } else {
      if (this.hasFlag('fought_back')) {
        out.push('守粮那晚，他站在你身侧，没有退。');
      }
      if (this.hasFlag('bear')) {
        out.push('你背下骂名时，他第一次没有反驳。');
      }
      if (this.hasFlag('self_rule')) {
        out.push('你把指挥权交出去，他沉默了很久。');
      }
      if (this.hasFlag('order')) {
        out.push('你让他继续射击，他就再没抬头。');
      }
    }
    if (out.length === 0) {
      out.push('还没有值得记下的事。');
    }
    return out;
  }

  @Builder
  charRow(avatar: string, name: string, value: number, events: string[], hint: string) {
    Column({ space: 8 }) {
      Row({ space: 10 }) {
        Text(avatar)
          .fontSize(16)
          .fontColor(C_GOLD_LIGHT)
          .textAlign(TextAlign.Center)
          .width(38)
          .height(38)
          .borderRadius(19)
          .backgroundColor('#1E1810')
          .border({ width: 1, color: C_LINE })
        Column({ space: 6 }) {
          Row() {
            Text(name)
              .fontSize(13)
              .fontWeight(FontWeight.Medium)
              .fontColor(C_TEXT)
            Blank()
            Text(relStatus(value))
              .fontSize(11)
              .fontColor(this.relColor(value))
          }
          .width('100%')

          Row() {
            Column()
              .width(`${value}%`)
              .height(4)
              .borderRadius(2)
              .backgroundColor(this.relColor(value))
          }
          .width('100%')
          .height(4)
          .borderRadius(2)
          .backgroundColor('#241C14')
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')

      Column({ space: 4 }) {
        ForEach(events, (line: string, idx: number) => {
          Row({ space: 6 }) {
            Text('·')
              .fontSize(11)
              .fontColor('#5B5348')
            Text(line)
              .fontSize(10)
              .lineHeight(16)
              .fontColor('#B9AC97')
              .layoutWeight(1)
          }
          .width('100%')
          .alignItems(VerticalAlign.Top)
        }, (line: string, idx: number) => `${name}-${idx}-${line}`)

        Text(`未解锁 · ${hint}`)
          .fontSize(9)
          .fontColor('#4A4034')
          .margin({ top: 3 })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .padding(12)
    .borderRadius(9)
    .backgroundColor('#120E09')
    .border({ width: 1, color: '#2A2118' })
  }

  build() {
    Scroll() {
      Column({ space: 11 }) {
        Text('他们记得你的每一个决定。档案只显示状态，不显示数值。')
          .fontSize(10)
          .fontColor(C_SUB)
          .lineHeight(16)
          .width('100%')

        this.charRow('木', '老木匠', this.relCarpenter,
          this.charEvents('carpenter'), '他手里还留着那只削了一半的木鸟。')
        this.charRow('童', '小女孩', this.relGirl,
          this.charEvents('girl'), '她的名字，曾经写在一块木牌上。')
        this.charRow('兵', '年轻士兵', this.relSoldier,
          this.charEvents('soldier'), '他守过粮仓，也守过你的命令。')
      }
      .width('100%')
    }
    .layoutWeight(1)
    .scrollBar(BarState.Off)
    .width('100%')
  }
}
