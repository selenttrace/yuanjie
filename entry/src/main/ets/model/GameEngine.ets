import { CheckItem, Choice, GameState, HistoryEntry, SaveData } from './GameTypes';
import { findNode, requireNode } from './StoryData';

/** 数值边界：所有状态值永远落在 0-100 之间 */
export function clampStat(value: number): number {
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

export function createInitialState(): GameState {
  return new GameState();
}

export function hasFlag(state: GameState, flag: string): boolean {
  return state.flags.indexOf(flag) >= 0;
}

/**
 * 人性值的推导规则：
 * 1. 选项写了显式值，就用显式值；
 * 2. 否则牺牲人口 → 人性按牺牲量的一半下滑；
 * 3. 否则消耗资源去保人 → 人性小幅回升。
 */
function nextHumanity(state: GameState, choice: Choice): number {
  let delta: number = 0;
  if (choice.humanityDelta !== 0) {
    delta = choice.humanityDelta;
  } else if (choice.populationDelta < 0) {
    delta = Math.round(choice.populationDelta / 2);
  } else if (choice.resourceDelta < 0) {
    delta = 4;
  }
  return clampStat(state.humanity + delta);
}

/** 自我认同：显式值优先，否则按人性变化同步推导 */
function nextSelfTrust(state: GameState, choice: Choice, humanity: number): number {
  let delta: number = choice.trustDelta;
  if (delta === 0) {
    delta = Math.round((humanity - state.humanity) * 0.8);
  }
  return clampStat(state.selfTrust + delta);
}

/** 矿脉开采会永久削弱树神根系 */
function nextRootStability(state: GameState, choice: Choice): number {
  if (state.flags.indexOf(choice.flag) >= 0) {
    return state.rootStability;
  }
  if (choice.flag === 'earth_broken') {
    return clampStat(state.rootStability - 35);
  }
  return state.rootStability;
}

/** 统计历史中“牺牲人口”的决策次数（用于异化判定） */
export function sacrificeCount(state: GameState): number {
  let count: number = 0;
  for (let i = 0; i < state.history.length; i++) {
    if (state.history[i].populationDelta < 0) {
      count += 1;
    }
  }
  return count;
}

/** 共情危机：人口 / 人性 / 自我认同任一崩盘即成立。
 *  界面预警、角色状态、结局异化三处共用这唯一口径，保证判定一致。 */
export function isEmpathyCrisis(population: number, humanity: number, selfTrust: number): boolean {
  return population <= 20 || humanity < 25 || selfTrust <= 20;
}

/** 内在声音的固定顺序，用于统计与并列时的取舍 */
const VOICES: string[] = ['共情', '理性', '怀疑', '承担', '压抑'];

/** 统计本局每种声音出现了几次，返回如「共情 3 · 理性 2」 */
export function voiceLine(history: HistoryEntry[]): string {
  const counts: number[] = [0, 0, 0, 0, 0];
  for (let i = 0; i < history.length; i++) {
    const idx: number = VOICES.indexOf(history[i].voice);
    if (idx >= 0) {
      counts[idx] += 1;
    }
  }
  const parts: string[] = [];
  for (let i = 0; i < VOICES.length; i++) {
    if (counts[i] > 0) {
      parts.push(`${VOICES[i]} ${counts[i]}`);
    }
  }
  return parts.length > 0 ? parts.join(' · ') : '尚无记录';
}

/** 出现次数最多的声音；并列时按固定顺序取前者 */
export function dominantVoice(history: HistoryEntry[]): string {
  const counts: number[] = [0, 0, 0, 0, 0];
  for (let i = 0; i < history.length; i++) {
    const idx: number = VOICES.indexOf(history[i].voice);
    if (idx >= 0) {
      counts[idx] += 1;
    }
  }
  let best: number = 0;
  for (let i = 1; i < counts.length; i++) {
    if (counts[i] > counts[best]) {
      best = i;
    }
  }
  return counts[best] > 0 ? VOICES[best] : '';
}

/** 隐藏结局的逐条条件；结局页只展示，不提前泄题 */
export function revealChecks(state: GameState): CheckItem[] {
  const checks: CheckItem[] = [];
  checks.push(new CheckItem('序章曾质疑人类值得被救', hasFlag(state, 'yuan_doubt')));
  checks.push(new CheckItem('记住每一个名字', hasFlag(state, 'names')));
  checks.push(new CheckItem('背下所有骂名', hasFlag(state, 'bear')));
  checks.push(new CheckItem('没有挖穿地脉', !hasFlag(state, 'earth_broken')));
  checks.push(new CheckItem('至少两次选择保人', state.protectCount >= 2));
  checks.push(new CheckItem('最后一战撑住防线', hasFlag(state, 'battle_hold')));
  checks.push(new CheckItem('人性不低于 80', state.humanity >= 80));
  return checks;
}

/**
 * 执行一次选择：复制状态、结算数值、写入历史与隐藏标记。
 * 返回新对象，保证 @State 能感知变化。
 */
export function applyChoice(state: GameState, choice: Choice, nodeTitle: string): GameState {
  const next = new GameState();
  next.nodeId = choice.nextId;
  next.resource = clampStat(state.resource + choice.resourceDelta);
  next.population = clampStat(state.population + choice.populationDelta);
  next.humanity = nextHumanity(state, choice);
  next.selfTrust = nextSelfTrust(state, choice, next.humanity);
  next.rootStability = nextRootStability(state, choice);
  next.protectCount = state.protectCount + (choice.protectLife ? 1 : 0);

  // 人物关系：只累加变化量，0 保持不变；始终落在 0-100
  next.relCarpenter = clampStat(state.relCarpenter + choice.relCarpenter);
  next.relGirl = clampStat(state.relGirl + choice.relGirl);
  next.relSoldier = clampStat(state.relSoldier + choice.relSoldier);
  // 初始立场只在序章写入一次，后续选择不改写
  next.stance = choice.stance.length > 0 ? choice.stance : state.stance;

  next.flags = state.flags.slice();
  if (choice.flag.length > 0 && next.flags.indexOf(choice.flag) < 0) {
    next.flags.push(choice.flag);
  }

  next.history = state.history.slice();
  next.history.push(new HistoryEntry(nodeTitle, choice.label, choice.resourceDelta,
    choice.populationDelta, next.resource, next.population, choice.voice));
  if (next.history.length > 100) {
    next.history.splice(0, next.history.length - 100);
  }
  return next;
}

/**
 * 结局判定（按优先级，先命中先返回）：
 * 1. 共情危机（人口 / 人性 / 自我认同任一崩盘）→ 守护者异化；
 * 2. 根基跌破底线 → 文明断代；
 * 3. 从开始就怀疑、记住名字、背下骂名、未挖穿地脉、至少两次保人、最后一战没崩 → 隐藏结局；
 * 4. 其余 → 最后的守护者。
 */
export function resolveEndingId(state: GameState): string {
  if (isEmpathyCrisis(state.population, state.humanity, state.selfTrust)) {
    return 'end_alienation';
  }
  if (state.resource <= 20) {
    return 'end_wipe';
  }
  if (state.humanity >= 80 && hasFlag(state, 'yuan_doubt') && hasFlag(state, 'names') &&
    hasFlag(state, 'bear') && !hasFlag(state, 'earth_broken') &&
    state.protectCount >= 2 && hasFlag(state, 'battle_hold')) {
    return 'end_redeem';
  }
  return 'end_true';
}

/** 人物关系状态词：界面只展示状态，不暴露精确数值 */
export function relStatus(value: number): string {
  if (value <= 20) {
    return '敌对';
  }
  if (value <= 40) {
    return '疏远';
  }
  if (value <= 60) {
    return '普通';
  }
  if (value <= 80) {
    return '信任';
  }
  return '深度信任';
}

/** 初始立场的中文描述，用于命运轨迹与档案 */
export function stanceLabel(stance: string): string {
  if (stance === 'belief') {
    return '承诺拯救人类';
  }
  if (stance === 'doubt') {
    return '曾认为人类不值得被救赎';
  }
  return '尚未表态';
}

/** 从本地存档字符串恢复状态；非法数据一律拒绝并回到初始 */
export function restoreState(raw: string): GameState | null {
  let data: SaveData | null = null;
  try {
    data = JSON.parse(raw) as SaveData;
  } catch (error) {
    return null;
  }
  if (data === null || data === undefined) {
    return null;
  }
  if (typeof data.nodeId !== 'string') {
    return null;
  }
  if (findNode(data.nodeId) === undefined) {
    return null;
  }

  const state = new GameState();
  state.nodeId = data.nodeId;
  state.resource = clampStat(typeof data.resource === 'number' ? data.resource : 100);
  state.population = clampStat(typeof data.population === 'number' ? data.population : 100);
  state.humanity = clampStat(typeof data.humanity === 'number' ? data.humanity : 100);
  if (typeof data.selfTrust === 'number') {
    state.selfTrust = clampStat(data.selfTrust);
  } else if (typeof data.yunTrust === 'number') {
    state.selfTrust = clampStat(data.yunTrust);
  } else {
    state.selfTrust = 100;
  }
  state.protectCount = typeof data.protectCount === 'number' ? Math.max(0, Math.round(data.protectCount)) : 0;

  // 人物关系：旧档缺失时默认中立 50
  state.relCarpenter = clampStat(typeof data.relCarpenter === 'number' ? data.relCarpenter : 50);
  state.relGirl = clampStat(typeof data.relGirl === 'number' ? data.relGirl : 50);
  state.relSoldier = clampStat(typeof data.relSoldier === 'number' ? data.relSoldier : 50);

  state.flags = [];
  if (Array.isArray(data.flags)) {
    const rawFlags = data.flags as string[];
    for (let i = 0; i < rawFlags.length; i++) {
      if (typeof rawFlags[i] === 'string' && rawFlags[i].length > 0 && state.flags.indexOf(rawFlags[i]) < 0) {
        state.flags.push(rawFlags[i]);
      }
    }
  }

  if (typeof data.rootStability === 'number') {
    state.rootStability = clampStat(data.rootStability);
  } else {
    let root: number = 100;
    if (state.flags.indexOf('earth_broken') >= 0) {
      root -= 35;
    }
    state.rootStability = clampStat(root);
  }

  state.history = [];
  if (Array.isArray(data.history)) {
    const rawHistory = data.history as HistoryEntry[];
    for (let i = 0; i < rawHistory.length; i++) {
      const item = rawHistory[i];
      if (item === null || item === undefined || typeof item.title !== 'string') {
        continue;
      }
      state.history.push(new HistoryEntry(item.title,
        typeof item.decision === 'string' ? item.decision : '',
        typeof item.resourceDelta === 'number' ? item.resourceDelta : 0,
        typeof item.populationDelta === 'number' ? item.populationDelta : 0,
        clampStat(typeof item.resourceAfter === 'number' ? item.resourceAfter : 100),
        clampStat(typeof item.populationAfter === 'number' ? item.populationAfter : 100),
        typeof item.voice === 'string' ? item.voice : ''));
    }
  }

  if (typeof data.protectCount !== 'number') {
    for (let i = 0; i < state.history.length; i++) {
      const entry = state.history[i];
      if (entry.resourceDelta < 0 && entry.populationDelta === 0) {
        state.protectCount += 1;
      }
    }
  }

  // 初始立场：新字段优先，旧档从 yuan_doubt 标记反推
  if (typeof data.stance === 'string' && (data.stance === 'belief' || data.stance === 'doubt')) {
    state.stance = data.stance;
  } else if (state.flags.indexOf('yuan_doubt') >= 0) {
    state.stance = 'doubt';
  } else {
    state.stance = '';
  }
  return state;
}

/** 节点是否合法（防止存档指向已删除节点） */
export function isNodeReachable(id: string): boolean {
  return findNode(id) !== undefined;
}

export function nextNodeId(choice: Choice, state: GameState): string {
  if (choice.nextId === 'AUTO_ENDING') {
    return resolveEndingId(state);
  }
  return requireNode(choice.nextId).id;
}
