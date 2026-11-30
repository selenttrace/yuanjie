import { C_SUB, C_TEXT } from '../common/Theme';

/**
 * 顶部 HUD 单条资源：暗黑奇幻风格的细长刻度条
 */
@Component
export struct ResourceBar {
  @Prop labelText: string = '';
  @Prop value: number = 100;
  @Prop barColor: string = '#D9B26A';
  @Prop danger: boolean = false;

  build() {
    Column({ space: 6 }) {
      Row() {
        Text(this.labelText)
          .fontSize(11)
          .fontColor(C_SUB)
          .letterSpacing(1)
        Blank()
        Text(`${this.value}`)
          .fontSize(15)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.danger ? '#E28A76' : C_TEXT)
      }
      .width('100%')

      Stack({ alignContent: Alignment.Start }) {
        Row()
          .width('100%')
          .height(4)
          .borderRadius(2)
          .backgroundColor('#221B13')
        Row()
          .width(`${this.value}%`)
          .height(4)
          .borderRadius(2)
          .linearGradient({
            angle: 90,
            colors: [[this.danger ? '#C8553D' : this.barColor, 0.0],
              [this.danger ? '#7A2A20' : this.barColor, 1.0]]
          })
          .animation({ duration: 420, curve: Curve.EaseOut })
      }
      .width('100%')
      .height(4)
    }
    .width('100%')
  }
}
