/**
 * 游戏数据结构：剧情节点、选项、状态、历史记录。
 * 公开数值：文明根基 / 虚拟人口；隐藏数值：人性 / 树神根系 / 自我认同。
 */

/** 选项：一次抉择及其代价 */
export class Choice {
  label: string = '';
  nextId: string = '';
  /** 文明根基变化量，负数表示消耗 */
  resourceDelta: number = 0;
  /** 虚拟人口变化量，负数表示牺牲 */
  populationDelta: number = 0;
  /** 选择后写入的隐藏标记，空串表示无 */
  flag: string = '';
  /** 写入实验档案的一行摘要 */
  record: string = '';
  /** 人性值显式变化量；为 0 时由引擎按代价推导 */
  humanityDelta: number = 0;
  /** 自我认同显式变化量；为 0 时按人性变化推导 */
  trustDelta: number = 0;
  /** 是否属于“优先保护个体生命”的选择 */
  protectLife: boolean = false;
  /** 这条选择由哪种内在声音说出：理性 / 共情 / 怀疑 / 承担 / 压抑 */
  voice: string = '';
  /** 人物关系变化：老木匠 */
  relCarpenter: number = 0;
  /** 人物关系变化：小女孩 */
  relGirl: number = 0;
  /** 人物关系变化：年轻士兵 */
  relSoldier: number = 0;
  /** 初始立场记录：'belief'（承诺拯救）/ 'doubt'（追问代价）/ ''（不改写） */
  stance: string = '';

  constructor(label: string, nextId: string, resourceDelta: number, populationDelta: number,
    flag: string, record: string, humanityDelta: number = 0, trustDelta: number = 0,
    protectLife: boolean = false, voice: string = '', relCarpenter: number = 0,
    relGirl: number = 0, relSoldier: number = 0, stance: string = '') {
    this.label = label;
    this.nextId = nextId;
    this.resourceDelta = resourceDelta;
    this.populationDelta = populationDelta;
    this.flag = flag;
    this.record = record;
    this.humanityDelta = humanityDelta;
    this.trustDelta = trustDelta;
    this.protectLife = protectLife;
    this.voice = voice;
    this.relCarpenter = relCarpenter;
    this.relGirl = relGirl;
    this.relSoldier = relSoldier;
    this.stance = stance;
  }
}

/** 依据隐藏标记追加的段落 */
export class FlagText {
  flag: string = '';
  text: string = '';

  constructor(flag: string, text: string) {
    this.flag = flag;
    this.text = text;
  }
}

/** 装备部位 */
export type EquipSlot = 'helmet' | 'chest' | 'gauntlet' | 'greaves';
/** 套装路线：守护者（→天使）/ 神树共鸣 / 灰烬征服者 */
export type SetKind = 'guardian' | 'tree' | 'ash';

/** 单件装备 */
export interface EquipPiece {
  slot: EquipSlot;
  name: string;
  attack: number;
  defense: number;
  desc: string;
}

/** 一套装备：四件部位 + 2/4 件套效果 + 觉醒名 */
export interface ArmorSet {
  kind: SetKind;
  name: string;
  awakenedName: string;
  twoPiece: string;
  fourPiece: string;
  pieces: EquipPiece[];
}

/** 单个场景的媒体配置：没有素材的节点保持 undefined，界面自动回退纯文字 */
export interface SceneMedia {
  /** 场景背景图（横版），如 $r('app.media.story_famine') */
  backgroundImage?: ResourceStr;
  /** 插画/立绘，支持点击放大 */
  illustration?: ResourceStr;
  /** 背景音乐（rawfile 相对路径，如 'audio/bgm_famine.mp3'） */
  backgroundMusic?: string;
  /** 环境音（风声、矿镐、战鼓等，rawfile 相对路径） */
  ambientAudio?: string;
  /** 配音（rawfile 相对路径） */
  voiceAudio?: string;
}

/** 一条剧情节点 */
export class StoryNode {
  id: string = '';
  speaker: string = '';
  scene: string = '';
  title: string = '';
  text: string = '';
  /** 章节题记（古人名言），用于对照而非说教 */
  epigraph: string = '';
  /** 题记出处，如「《孟子·尽心下》」 */
  epigraphSource: string = '';
  /** 场景媒体；未配置时为 undefined，回退渐变与纯文字 */
  media?: SceneMedia;
  /** 进入该节点时展示的结算行，如「文明根基 -30」 */
  deltaText: string = '';
  /** 结局类型：'' | 'alienation' | 'wipe' | 'redeem' | 'true' */
  endingKind: string = '';
  /** 人口低于 40 时追加的段落 */
  lowPopText: string = '';
  /** 人性值不高于 40 时追加的段落 */
  lowHumanityText: string = '';
  choices: Choice[] = [];
  flagTexts: FlagText[] = [];
}

export function makeNode(id: string, speaker: string, scene: string, title: string, text: string): StoryNode {
  const node = new StoryNode();
  node.id = id;
  node.speaker = speaker;
  node.scene = scene;
  node.title = title;
  node.text = text;
  return node;
}

export function makeFlagText(flag: string, text: string): FlagText {
  return new FlagText(flag, text);
}

/** 存档结构版本：加字段时递增，旧档按缺失字段兼容 */
export const SAVE_SCHEMA_VERSION: number = 3;

/** 游戏状态，整体替换以触发 UI 刷新 */
export class GameState {
  schemaVersion: number = SAVE_SCHEMA_VERSION;
  nodeId: string = 'prologue_1';
  resource: number = 100;
  population: number = 100;
  /** 隐藏人性值：守护者是否仍把个体当人，而不是耗材 */
  humanity: number = 100;
  /** 隐藏：树神根系稳定度，受矿脉开采影响 */
  rootStability: number = 100;
  /** 隐藏：自我认同，独立于人性 */
  selfTrust: number = 100;
  /** 优先保护个体生命的决策次数 */
  protectCount: number = 0;
  /** 人物关系值（0-100，内部保存，界面只显示状态词）：老木匠 / 小女孩 / 年轻士兵 */
  relCarpenter: number = 50;
  relGirl: number = 50;
  relSoldier: number = 50;
  /** 初始立场：'belief' 承诺拯救 / 'doubt' 追问代价 / '' 尚未表态 */
  stance: string = '';
  flags: string[] = [];
  history: HistoryEntry[] = [];
}

/** 实验档案中的一条记录 */
export class HistoryEntry {
  title: string = '';
  decision: string = '';
  resourceDelta: number = 0;
  populationDelta: number = 0;
  resourceAfter: number = 0;
  populationAfter: number = 0;
  /** 这次选择由哪种内在声音说出；推进型选择为空 */
  voice: string = '';

  constructor(title: string, decision: string, resourceDelta: number, populationDelta: number,
    resourceAfter: number, populationAfter: number, voice: string = '') {
    this.title = title;
    this.decision = decision;
    this.resourceDelta = resourceDelta;
    this.populationDelta = populationDelta;
    this.resourceAfter = resourceAfter;
    this.populationAfter = populationAfter;
    this.voice = voice;
  }
}

/** 结局页的隐藏条件检查项 */
export class CheckItem {
  label: string = '';
  ok: boolean = false;

  constructor(label: string, ok: boolean) {
    this.label = label;
    this.ok = ok;
  }
}

/** 树神防线战斗结果 */
export class BattleResult {
  held: boolean = false;
  resourceDelta: number = 0;
  populationDelta: number = 0;
  stability: number = 0;
  defense: number = 0;
  treeHp: number = 100;
}

/** 存档序列化结构（用于校验被篡改的存档） */
export interface SaveData {
  schemaVersion?: number;
  nodeId: string;
  resource: number;
  population: number;
  humanity: number;
  rootStability: number;
  selfTrust: number;
  /** 旧版字段，仅用于兼容读取 */
  yunTrust?: number;
  protectCount: number;
  /** 人物关系与初始立场：旧档缺失时按默认中立恢复 */
  relCarpenter?: number;
  relGirl?: number;
  relSoldier?: number;
  stance?: string;
  flags: string[];
  history: HistoryEntry[];
}
