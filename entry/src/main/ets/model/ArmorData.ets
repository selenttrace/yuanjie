import { ArmorSet, EquipPiece, HistoryEntry, SetKind } from './GameTypes';
import { dominantVoice } from './GameEngine';

/**
 * 三套装备：守护者（→天使）、神树共鸣、灰烬征服者。
 * 套装不是刷怪掉落，而是玩家一路选择留下的「道路痕迹」：
 *  - 开局立场决定归属路线（守护人类 / 守护神树 / 不站队）；
 *  - 数值与 Flag 决定是否觉醒；
 *  - 守护者前期弱、后期觉醒为天使，兑现「前期忍耐，后期兑现」的成长感。
 */

function piece(slot: 'helmet' | 'chest' | 'gauntlet' | 'greaves', name: string,
  attack: number, defense: number, desc: string): EquipPiece {
  return { slot: slot, name: name, attack: attack, defense: defense, desc: desc };
}

/** 守护者套装：守护人类路线，前期攻弱防强，觉醒为天使 */
const GUARDIAN: ArmorSet = {
  kind: 'guardian',
  name: '守护者',
  awakenedName: '天使',
  twoPiece: '濒危时保护队友，减少一次牺牲',
  fourPiece: '觉醒为天使套装：全属性大幅提升',
  pieces: [
    piece('helmet', '守望头冠', 2, 4, '檐口刻着第一个被你救下的人的名字'),
    piece('chest', '守誓胸甲', 2, 5, '护心处有一道旧伤，和你的位置相同'),
    piece('gauntlet', '护民护手', 3, 3, '指节处磨得发亮，因为总是先伸手'),
    piece('greaves', '践雪腿甲', 2, 4, '走过每一场雪，从没往后退过')
  ]
};

/** 神树共鸣套装：守护神树路线，攻防均衡，擅长恢复与根系防御 */
const TREE: ArmorSet = {
  kind: 'tree',
  name: '神树共鸣',
  awakenedName: '树神之心',
  twoPiece: '生命缓慢恢复，根系共鸣增强',
  fourPiece: '消耗自身资源，强化神树防线',
  pieces: [
    piece('helmet', '根脉头冠', 3, 3, '额前垂下细根，像一顶活的桂冠'),
    piece('chest', '树心胸甲', 3, 3, '木纹会随呼吸明灭，像在说话'),
    piece('gauntlet', '藤缚护手', 3, 3, '藤蔓缠进指缝，握刀时格外稳'),
    piece('greaves', '根系腿甲', 3, 3, '踩过的地方，土会微微发软')
  ]
};

/** 灰烬征服者套装：强攻路线，牺牲防御换爆发 */
const ASH: ArmorSet = {
  kind: 'ash',
  name: '灰烬征服者',
  awakenedName: '灰烬君主',
  twoPiece: '短时间提高伤害',
  fourPiece: '压制敌人，代价是资源与生命的消耗',
  pieces: [
    piece('helmet', '灰烬战盔', 5, 1, '被火舔过，反而更硬'),
    piece('chest', '焦痕胸甲', 4, 2, '焦黑之下，还有几处没结痂'),
    piece('gauntlet', '碎火护手', 5, 1, '握拳时会掉下火星'),
    piece('greaves', '踏火腿甲', 4, 2, '一路踏过的地方，草都烧短了')
  ]
};

const SETS: ArmorSet[] = [GUARDIAN, TREE, ASH];

/** 按套装类型取定义 */
export function armorSetOf(kind: SetKind): ArmorSet {
  for (let i = 0; i < SETS.length; i++) {
    if (SETS[i].kind === kind) {
      return SETS[i];
    }
  }
  return GUARDIAN;
}

/** 三套套装的全部静态数据（档案页遍历展示） */
export function allArmorSets(): ArmorSet[] {
  return SETS;
}

/** 统计历史中「牺牲人口」的决策次数 */
function sacrificeTimes(history: HistoryEntry[]): number {
  let count: number = 0;
  for (let i = 0; i < history.length; i++) {
    if (history[i].populationDelta < 0) {
      count += 1;
    }
  }
  return count;
}

/**
 * 根据开局立场与主导声音，推导玩家归属的套装路线。
 *  - 承诺拯救 → 守护者；
 *  - 不值得救赎 → 神树共鸣；
 *  - 尚未表态 → 由主导声音决定：理性/压抑走灰烬征服者，否则守护者。
 */
export function resolveSetKind(stance: string, history: HistoryEntry[]): SetKind {
  if (stance === 'belief') {
    return 'guardian';
  }
  if (stance === 'doubt') {
    return 'tree';
  }
  const voice: string = dominantVoice(history);
  if (voice === '理性' || voice === '压抑') {
    return 'ash';
  }
  return 'guardian';
}

/**
 * 套装是否觉醒：
 *  - 守护者：坚持保人且人性不低 → 觉醒为天使；
 *  - 神树共鸣：根系稳定 → 觉醒为树神之心；
 *  - 灰烬征服者：牺牲够多 → 觉醒为灰烬君主。
 */
export function isSetAwakened(kind: SetKind, protectCount: number, humanity: number,
  rootStability: number, history: HistoryEntry[]): boolean {
  if (kind === 'guardian') {
    return protectCount >= 2 && humanity >= 80;
  }
  if (kind === 'tree') {
    return rootStability >= 80;
  }
  return sacrificeTimes(history) >= 2;
}

/** 当前套装的中文名（未觉醒名 / 觉醒名） */
export function armorName(kind: SetKind, awakened: boolean): string {
  const set: ArmorSet = armorSetOf(kind);
  return awakened ? set.awakenedName : set.name;
}
