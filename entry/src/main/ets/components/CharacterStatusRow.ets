import { C_CARD, C_EMBER_TEXT, C_GOLD, C_LINE, C_SUB, C_TEXT, C_TEAL, C_YANG, C_YUN } from '../common/Theme';
import { empathyStatus, isFinalPhase, playerStatus, reasonStatus } from '../model/CharacterState';

/**
 * 单主角心理剖面：一个角色，三种内在状态。
 * 不显示隐藏数值，只用状态词呈现。
 */
@Component
export struct CharacterStatusRow {
  @Prop population: number = 100;
  @Prop resource: number = 100;
  @Prop humanity: number = 100;
  @Prop selfTrust: number = 100;
  @Prop nodeId: string = '';
  @Prop doubt: boolean = false;
  @Prop planDig: boolean = false;

  private statusColor(text: string): string {
    if (text === '崩溃') {
      return C_EMBER_TEXT;
    }
    if (text === '看穿' || text === '共情') {
      return C_GOLD;
    }
    if (text === '坚定') {
      return C_TEAL;
    }
    return C_SUB;
  }

  build() {
    Column({ space: 12 }) {
      Row({ space: 10 }) {
        Stack() {
          Text('沈')
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .fontColor(C_TEXT)
        }
        .width(38)
        .height(38)
        .borderRadius(19)
        .backgroundColor(C_CARD)
        .border({ width: 1, color: C_LINE })

        Column({ space: 2 }) {
          Text('沈垣')
            .fontSize(13)
            .fontWeight(FontWeight.Medium)
            .fontColor(C_TEXT)
          Text('唯一入局者 · 心理剖面')
            .fontSize(9)
            .fontColor(C_SUB)
        }
        .alignItems(HorizontalAlign.Start)

        Blank()
      }
      .width('100%')

      Row({ space: 8 }) {
        this.statusChip('行动', playerStatus(this.doubt, this.planDig), C_GOLD)
        this.statusChip('理性', reasonStatus(this.resource, this.population, isFinalPhase(this.nodeId)), C_YANG)
        this.statusChip('共情', empathyStatus(this.population, this.humanity, this.selfTrust), C_YUN)
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)
    }
    .width('100%')
    .padding(14)
    .borderRadius(8)
    .backgroundColor('#0F0C08')
    .border({ width: 1, color: '#2A2118' })
  }

  @Builder
  statusChip(label: string, status: string, color: string) {
    Column({ space: 4 }) {
      Text(label)
        .fontSize(9)
        .fontColor(C_SUB)
      Text(status)
        .fontSize(12)
        .fontColor(this.statusColor(status))
        .padding({ left: 8, right: 8, top: 2, bottom: 2 })
        .borderRadius(9)
        .border({ width: 1, color: this.statusColor(status) })
    }
    .layoutWeight(1)
    .alignItems(HorizontalAlign.Center)
  }
}
