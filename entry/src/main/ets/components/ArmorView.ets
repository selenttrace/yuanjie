import { ArmorSet, EquipPiece, HistoryEntry, SetKind } from '../model/GameTypes';
import { allArmorSets, armorName, armorSetOf, isSetAwakened, resolveSetKind } from '../model/ArmorData';
import { C_EMBER_TEXT, C_GOLD, C_GOLD_LIGHT, C_SUB, C_TEAL, C_TEXT } from '../common/Theme';

const SLOT_NAME: string[] = ['头盔', '胸甲', '护手', '腿甲'];

/**
 * 装备档案：三套装备 + 当前归属路线 + 觉醒状态。
 * 套装由立场派生、由数值觉醒，是玩家一路选择的「道路痕迹」。
 */
@Component
export struct ArmorView {
  @Prop stance: string = '';
  @Prop protectCount: number = 0;
  @Prop humanity: number = 100;
  @Prop rootStability: number = 100;
  @Prop history: HistoryEntry[] = [];

  private setColor(kind: SetKind): string {
    if (kind === 'guardian') {
      return C_GOLD;
    }
    if (kind === 'tree') {
      return C_TEAL;
    }
    return C_EMBER_TEXT;
  }

  @Builder
  pieceRow(piece: EquipPiece) {
    Row({ space: 8 }) {
      Text(piece.name)
        .fontSize(12)
        .fontColor(C_TEXT)
        .width(96)
      Text(`攻 +${piece.attack}  防 +${piece.defense}`)
        .fontSize(10)
        .fontColor(C_GOLD_LIGHT)
      Blank()
      Text(piece.desc)
        .fontSize(9)
        .fontColor('#8E8471')
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .layoutWeight(1)
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  setCard(set: ArmorSet, active: boolean, awakened: boolean) {
    Column({ space: 7 }) {
      Row() {
        Text(awakened ? set.awakenedName : set.name)
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.setColor(set.kind))
        if (active) {
          Text('· 你的路线')
            .fontSize(9)
            .fontColor('#8E8471')
        }
        Blank()
        if (awakened) {
          Text('已觉醒')
            .fontSize(9)
            .fontColor(this.setColor(set.kind))
        }
      }
      .width('100%')

      ForEach(set.pieces, (p: EquipPiece, idx: number) => {
        this.pieceRow(p)
      }, (p: EquipPiece) => `${set.kind}-${p.slot}`)

      Divider().color('#241C14')

      Text(`两件：${set.twoPiece}`)
        .fontSize(10)
        .fontColor('#B9AC97')
        .width('100%')
      Text(`四件：${set.fourPiece}`)
        .fontSize(10)
        .fontColor('#B9AC97')
        .width('100%')
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding(12)
    .borderRadius(9)
    .backgroundColor(active ? '#1A1610' : '#120E09')
    .border({ width: 1, color: active ? this.setColor(set.kind) : '#2A2118' })
  }

  build() {
    Scroll() {
      Column({ space: 11 }) {
        Text('套装是你一路选择的痕迹，不是掉落。')
          .fontSize(10)
          .fontColor(C_SUB)
          .lineHeight(16)
          .width('100%')

        ForEach(allArmorSets(), (set: ArmorSet) => {
          this.setCard(set,
            resolveSetKind(this.stance, this.history) === set.kind,
            isSetAwakened(set.kind, this.protectCount, this.humanity, this.rootStability, this.history))
        }, (set: ArmorSet) => set.kind)

        Column({ space: 5 }) {
          Text('当前归属')
            .fontSize(10)
            .fontColor(C_GOLD)
            .letterSpacing(1)
            .width('100%')
          Text(armorName(resolveSetKind(this.stance, this.history),
            isSetAwakened(resolveSetKind(this.stance, this.history), this.protectCount,
              this.humanity, this.rootStability, this.history)))
            .fontSize(13)
            .fontWeight(FontWeight.Medium)
            .fontColor(C_TEXT)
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
