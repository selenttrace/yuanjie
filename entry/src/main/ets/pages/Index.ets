import { common } from '@kit.AbilityKit';
import { media } from '@kit.MediaKit';
import { BattleResult, CheckItem, Choice, GameState, HistoryEntry, StoryNode } from '../model/GameTypes';
import {
  applyChoice, clampStat, createInitialState, dominantVoice, isEmpathyCrisis, resolveEndingId,
  revealChecks, voiceLine
} from '../model/GameEngine';
import { endingName, requireNode } from '../model/StoryData';
import { SaveManager } from '../model/SaveManager';
import { ResourceBar } from '../components/ResourceBar';
import { HomeView } from '../components/HomeView';
import { BattleView } from '../components/BattleView';
import { CharacterStatusRow } from '../components/CharacterStatusRow';
import { FateMapView } from '../components/FateMapView';
import { CharacterArchiveView } from '../components/CharacterArchiveView';
import { ArmorView } from '../components/ArmorView';
import { ExperimentLogEntry, experimentLogs } from '../model/ExperimentLog';
import {
  C_BG_BOTTOM, C_BG_MID, C_BG_TOP, C_CARD, C_CARD_SOLID, C_EMBER_TEXT, C_GOLD, C_GOLD_LIGHT,
  C_LINE, C_PLUM, C_RED_BOTTOM, C_RED_MID, C_RED_TOP, C_SUB, C_SYS, C_TEAL, C_TEXT, C_YANG
} from '../common/Theme';

/** 数值变化飘字：选择或战斗结算后短暂浮起展示的增减量 */
interface Floater {
  id: number;
  label: string;
  delta: number;
}

/** 待展示的数值增减量（尚未生成 id） */
interface FloaterDelta {
  label: string;
  delta: number;
}

/** 结局图鉴条目 */
interface EndingGalleryItem {
  kind: string;
  name: string;
  desc: string;
}

/** 逐字显示节奏：每 14ms 推进 2 个字符，约每秒 140 字 */
const TYPE_INTERVAL: number = 14;
const TYPE_STEP: number = 2;

@Entry
@Component
struct Index {
  @State screen: string = 'home';
  @State state: GameState = createInitialState();
  @State node: StoryNode = requireNode('prologue_1');
  @State ready: boolean = false;
  @State saveAvailable: boolean = false;
  @State saveSummary: string = '';
  @State showArchive: boolean = false;
  @State showSettings: boolean = false;
  @State archiveTab: number = 0;
  @State saveTip: string = '';
  @State battleStability: number = 100;
  /** 逐字显示中的可见文本；完整文本保存在 fullText */
  @State shownText: string = '';
  @State typing: boolean = false;
  /** 横屏时剧情与选项分两栏，竖屏保持单栏 */
  @State wide: boolean = false;
  /** 背景音乐开关 */
  @State bgmOn: boolean = true;
  /** 环境音 / 配音开关 */
  @State sfxOn: boolean = true;
  /** 数值变化飘字列表 */
  @State floaters: Floater[] = [];
  /** 跨周目已解锁的结局 */
  @State unlockedEndings: string[] = [];
  /** 背景图 Ken Burns 呼吸缩放 */
  @State bgScale: number = 1.0;
  /** 章节转场显示的幕标题（空串时不显示） */
  @State chapterFlash: string = '';

  private started: boolean = false;
  private saveMgr: SaveManager = new SaveManager();
  private tipTimer: number = -1;
  private typeTimer: number = -1;
  private fullText: string = '';
  private bgmPlayer: media.AVPlayer | null = null;
  private ambientPlayer: media.AVPlayer | null = null;
  private voicePlayer: media.AVPlayer | null = null;
  private floaterSeq: number = 0;
  private bgTimer: number = -1;
  private bgZoomIn: boolean = true;
  private lastScene: string = '';
  private chapterFlashTimer: number = -1;

  aboutToAppear(): void {
    this.initGame();
  }

  aboutToDisappear(): void {
    if (this.tipTimer >= 0) {
      clearTimeout(this.tipTimer);
      this.tipTimer = -1;
    }
    this.clearTypeTimer();
    if (this.bgTimer >= 0) {
      clearTimeout(this.bgTimer);
      this.bgTimer = -1;
    }
    this.stopAndRelease(this.bgmPlayer);
    this.stopAndRelease(this.ambientPlayer);
    this.stopAndRelease(this.voicePlayer);
  }

  onPageHide(): void {
    if (this.started) {
      this.persist();
    }
  }

  /** 从后台回到前台时重新起播，避免热重载或切后台后停在半截 */
  onPageShow(): void {
    this.startBgBreath();
    if (this.ready && this.screen === 'game') {
      this.startTyping();
    }
  }

  private async initGame(): Promise<void> {
    try {
      const host = this.getUIContext().getHostContext();
      if (host !== undefined) {
        await this.saveMgr.init(host as common.UIAbilityContext);
        this.unlockedEndings = await this.saveMgr.loadUnlockedEndings();
        const saved = await this.saveMgr.load();
        if (saved !== null) {
          this.state = saved;
          this.node = requireNode(saved.nodeId);
          this.lastScene = this.node.scene;
          this.markEndingUnlocked();
          this.saveAvailable = true;
          this.saveSummary = this.summaryOf(saved);
          this.started = true;
        }
      }
    } catch (error) {
      // 存档不可用时，主菜单照常可用
    }
    this.ready = true;
  }

  private async doSave(): Promise<void> {
    await this.saveMgr.save(this.state);
  }

  private persist(): void {
    // 存档内部有顺序队列 + flush，这里补上错误捕获，避免未处理的 Promise 拒绝
    this.doSave().catch((e: Error) => {
      // 存档失败不阻断游戏，下次选择时会重试
    });
  }

  private summaryOf(state: GameState): string {
    return `第 ${state.history.length} 次抉择 ｜ 根基 ${state.resource} ｜ 人口 ${state.population}`;
  }

  private startNew(): void {
    this.state = createInitialState();
    this.node = requireNode('prologue_1');
    this.screen = 'game';
    this.saveAvailable = true;
    this.saveSummary = this.summaryOf(this.state);
    this.started = true;
    this.showArchive = false;
    this.showSettings = false;
    this.saveTip = '';
    this.startTyping();
    this.persist();
  }

  private confirmNewGame(): void {
    if (!this.saveAvailable) {
      this.startNew();
      return;
    }
    this.getUIContext().showAlertDialog({
      title: '覆盖当前实验？',
      message: '已有的进度会被新的实验覆盖。',
      primaryButton: {
        value: '取消',
        action: () => {
        }
      },
      secondaryButton: {
        value: '开始新实验',
        fontColor: C_EMBER_TEXT,
        action: () => {
          this.startNew();
        }
      }
    });
  }

  private continueGame(): void {
    if (!this.saveAvailable) {
      return;
    }
    this.showArchive = false;
    this.showSettings = false;
    this.screen = 'game';
    this.startTyping();
  }

  private goHome(): void {
    this.persist();
    this.clearTypeTimer();
    this.typing = false;
    this.shownText = '';
    this.showArchive = false;
    this.showSettings = false;
    this.screen = 'home';
  }

  private choose(choice: Choice): void {
    if (this.node.endingKind.length > 0) {
      return;
    }
    const before: GameState = this.state;
    const nextState: GameState = applyChoice(this.state, choice, this.node.title);
    const deltas: FloaterDelta[] = [
      { label: '文明根基', delta: nextState.resource - before.resource },
      { label: '虚拟人口', delta: nextState.population - before.population }
    ];
    this.pushFloaters(deltas);
    let nextId: string = choice.nextId;

    if (nextId === 'BATTLE') {
      nextState.nodeId = 'defense_late';
      this.state = nextState;
      this.node = requireNode('defense_late');
      const baseStability: number = Math.min(100, 30 + Math.round(nextState.resource * 0.7));
      this.battleStability = Math.min(baseStability, nextState.rootStability);
      this.screen = 'battle';
      this.clearTypeTimer();
      this.typing = false;
      this.saveSummary = this.summaryOf(nextState);
      this.flashSaveTip();
      this.persist();
      return;
    }

    if (nextId === 'AUTO_ENDING') {
      nextId = resolveEndingId(nextState);
    }
    nextState.nodeId = nextId;
    this.state = nextState;
    this.node = requireNode(nextId);
    this.markEndingUnlocked();
    this.checkChapterTransition();
    this.startTyping();
    this.saveSummary = this.summaryOf(nextState);
    this.flashSaveTip();
    this.persist();
  }

  private finishBattle(result: BattleResult): void {
    const next = new GameState();
    // 保卫成功 → 假结束 + 自由探索 + 最终抉择；失败 → 树倒，落入四结局判定
    const targetId: string = result.held ? 'post_battle' : 'tree_fall';
    next.nodeId = targetId;
    next.resource = clampStat(this.state.resource + result.resourceDelta);
    next.population = clampStat(this.state.population + result.populationDelta);
    next.humanity = this.state.humanity;
    next.rootStability = this.state.rootStability;
    next.selfTrust = this.state.selfTrust;
    next.protectCount = this.state.protectCount;
    next.flags = this.state.flags.slice();
    if (result.held && next.flags.indexOf('battle_hold') < 0) {
      next.flags.push('battle_hold');
    }
    next.history = this.state.history.slice();
    next.history.push(new HistoryEntry('终局 ｜ 保卫树神',
      result.held ? '撑住三路攻势，守到最后一回合' : '防线被压穿，敌军涌入',
      result.resourceDelta, result.populationDelta, next.resource, next.population));

    this.state = next;
    const battleDeltas: FloaterDelta[] = [
      { label: '文明根基', delta: result.resourceDelta },
      { label: '虚拟人口', delta: result.populationDelta }
    ];
    this.pushFloaters(battleDeltas);
    this.node = requireNode(targetId);
    this.markEndingUnlocked();
    this.checkChapterTransition();
    this.screen = 'game';
    this.startTyping();
    this.saveAvailable = true;
    this.saveSummary = this.summaryOf(next);
    this.flashSaveTip();
    this.persist();
  }

  private flashSaveTip(): void {
    this.saveTip = '实验数据已存档';
    if (this.tipTimer >= 0) {
      clearTimeout(this.tipTimer);
    }
    this.tipTimer = setTimeout(() => {
      this.saveTip = '';
      this.tipTimer = -1;
    }, 1400);
  }

  /** 生成数值飘字，1.2s 后自动消失 */
  private pushFloaters(diffs: FloaterDelta[]): void {
    const added: Floater[] = [];
    for (const d of diffs) {
      if (d.delta === 0) {
        continue;
      }
      added.push({ id: this.floaterSeq++, label: d.label, delta: d.delta });
    }
    if (added.length === 0) {
      return;
    }
    this.floaters = this.floaters.concat(added);
    setTimeout(() => {
      this.floaters = this.floaters.filter(f => !added.some(a => a.id === f.id));
    }, 1200);
  }

  /** 进入结局节点时记录解锁（跨周目保留） */
  private markEndingUnlocked(): void {
    const kind: string = this.node.endingKind;
    if (kind.length > 0 && this.unlockedEndings.indexOf(kind) < 0) {
      this.unlockedEndings = this.unlockedEndings.concat([kind]);
      this.saveMgr.addUnlockedEnding(kind).catch(() => {});
    }
  }

  /** 背景图缓慢缩放呼吸（Ken Burns 效果，增强电影感） */
  private startBgBreath(): void {
    if (this.bgTimer >= 0) {
      return;
    }
    this.bgBreathStep();
  }

  private bgBreathStep(): void {
    this.bgZoomIn = !this.bgZoomIn;
    animateTo({ duration: 20000, curve: Curve.EaseInOut }, () => {
      this.bgScale = this.bgZoomIn ? 1.07 : 1.0;
    });
    this.bgTimer = setTimeout(() => {
      this.bgBreathStep();
    }, 20000);
  }

  /** 幕切换时触发章节标题转场 */
  private checkChapterTransition(): void {
    const scene: string = this.node.scene;
    if (scene.length > 0 && scene !== this.lastScene) {
      this.lastScene = scene;
      this.chapterFlash = scene;
      if (this.chapterFlashTimer >= 0) {
        clearTimeout(this.chapterFlashTimer);
      }
      this.chapterFlashTimer = setTimeout(() => {
        this.chapterFlash = '';
        this.chapterFlashTimer = -1;
      }, 1600);
    }
  }

  /** 某结局是否已解锁 */
  private isEndingUnlocked(kind: string): boolean {
    return this.unlockedEndings.indexOf(kind) >= 0;
  }

  /** 六种结局的图鉴条目 */
  private endingGalleryList(): EndingGalleryItem[] {
    const list: EndingGalleryItem[] = [
      { kind: 'alienation', name: '守护者的异化', desc: '黑红。人与树根逐渐融合，幸存者举着熏黑的木牌。' },
      { kind: 'wipe', name: '文明断代', desc: '灰白。空城、枯树，喊了两次集合，无人应声。' },
      { kind: 'redeem', name: '人类值得被救赎', desc: '金色。墙缝里透出一点新绿，木鸟终于削完。' },
      { kind: 'true', name: '最后的守护者', desc: '深绿微金。树倒了，你记得他们。' },
      { kind: 'cut', name: '人类的黎明', desc: '砍倒神树，把未来还给他们。' },
      { kind: 'guard', name: '树神的守望', desc: '继续守护神树，代价是与你为敌的人。' }
    ];
    return list;
  }

  private async restart(): Promise<void> {
    await this.saveMgr.clear();
    this.startNew();
  }

  private confirmRestart(): void {
    this.getUIContext().showAlertDialog({
      title: '终止本次实验？',
      message: '当前进度与本地存档会被清除，从最初那份问卷重新开始。',
      primaryButton: {
        value: '取消',
        action: () => {
        }
      },
      secondaryButton: {
        value: '重新开始',
        fontColor: C_EMBER_TEXT,
        action: () => {
          this.restart();
        }
      }
    });
  }

  private confirmClearSave(): void {
    this.getUIContext().showAlertDialog({
      title: '清除本地存档？',
      message: '所有决策记录、实验日志与角色状态都会丢失。',
      primaryButton: {
        value: '取消',
        action: () => {
        }
      },
      secondaryButton: {
        value: '清除',
        fontColor: C_EMBER_TEXT,
        action: () => {
          this.clearSave();
        }
      }
    });
  }

  private async clearSave(): Promise<void> {
    await this.saveMgr.clear();
    this.state = createInitialState();
    this.node = requireNode('prologue_1');
    this.saveAvailable = false;
    this.saveSummary = '';
    this.started = false;
    this.showArchive = false;
    this.showSettings = false;
    this.screen = 'home';
  }

  onBackPress(): boolean {
    if (this.showSettings) {
      this.showSettings = false;
      return true;
    }
    if (this.showArchive) {
      this.showArchive = false;
      return true;
    }
    if (this.screen === 'battle') {
      return true;
    }
    if (this.screen === 'game') {
      this.goHome();
      return true;
    }
    return false;
  }

  private isEnding(): boolean {
    return this.node.endingKind.length > 0;
  }

  private popDanger(): boolean {
    return this.state.population <= 20;
  }

  private resDanger(): boolean {
    return this.state.resource <= 20;
  }

  private empathyCrisis(): boolean {
    return isEmpathyCrisis(this.state.population, this.state.humanity, this.state.selfTrust);
  }

  private lowHumanity(): boolean {
    return this.state.humanity <= 40;
  }

  private isRedScene(): boolean {
    return this.isEnding() || this.node.id === 'tree_fall';
  }

  private bgColors(): Array<[ResourceColor, number]> {
    if (this.isRedScene()) {
      return [[C_RED_TOP, 0.0], [C_RED_MID, 0.5], [C_RED_BOTTOM, 1.0]];
    }
    return [[C_BG_TOP, 0.0], [C_BG_MID, 0.5], [C_BG_BOTTOM, 1.0]];
  }

  private speakerColor(): string {
    const speaker: string = this.node.speaker;
    if (speaker === '内心') {
      return C_PLUM;
    }
    if (speaker === '系统') {
      return C_SYS;
    }
    return C_TEXT;
  }

  private voiceColor(voice: string): string {
    if (voice === '共情') {
      return C_PLUM;
    }
    if (voice === '理性') {
      return C_YANG;
    }
    if (voice === '压抑') {
      return C_EMBER_TEXT;
    }
    return C_GOLD;
  }

  private avatarText(): string {
    if (this.node.speaker.length === 0) {
      return '系';
    }
    return this.node.speaker.substring(0, 1);
  }

  private avatarMuted(): boolean {
    return this.node.speaker === '内心' && this.empathyCrisis();
  }

  private avatarColor(): string {
    if (this.avatarMuted()) {
      return '#2A211B';
    }
    return '#1A140D';
  }

  private endingColor(): string {
    const kind: string = this.node.endingKind;
    if (kind === 'alienation') {
      return C_EMBER_TEXT;
    }
    if (kind === 'wipe') {
      return '#E0AE72';
    }
    if (kind === 'redeem') {
      return C_GOLD_LIGHT;
    }
    if (kind === 'cut') {
      return C_GOLD_LIGHT;
    }
    if (kind === 'guard') {
      return '#829B7A';
    }
    return C_GOLD;
  }

  private bodyText(): string {
    let text: string = this.node.text;
    let appended: number = 0;
    for (let i = 0; i < this.node.flagTexts.length; i++) {
      const flagText = this.node.flagTexts[i];
      if (appended >= 2) {
        break;
      }
      if (this.state.flags.indexOf(flagText.flag) >= 0) {
        text += '\n\n' + flagText.text;
        appended += 1;
      }
    }
    if (this.node.lowPopText.length > 0 && this.state.population < 40) {
      text += '\n\n' + this.node.lowPopText;
    }
    if (this.node.lowHumanityText.length > 0 && this.lowHumanity()) {
      text += '\n\n' + this.node.lowHumanityText;
    }
    return text;
  }

  /** 隐藏值的体感提示：不暴露数字，只给能感觉到的信号 */
  private bodySignal(): string {
    if (this.state.rootStability <= 45) {
      return '脚下的地偶尔轻轻晃一下，像有什么在很深的地方翻身。';
    }
    if (this.state.humanity <= 45) {
      return '你发现自己说话越来越像在念名单。';
    }
    if (this.state.selfTrust <= 45) {
      return '你已经很久没有问过自己，这样做对不对。';
    }
    return '';
  }

  private clearTypeTimer(): void {
    if (this.typeTimer >= 0) {
      clearInterval(this.typeTimer);
      this.typeTimer = -1;
    }
  }

  /** 节点媒体接入点：背景图已由 sceneBackdrop() 渲染；音频在此播放。 */
  private async stopAndRelease(p: media.AVPlayer | null): Promise<null> {
    if (p !== null) {
      try {
        await p.stop();
      } catch (e) {
      }
      try {
        await p.release();
      } catch (e) {
      }
    }
    return null;
  }

  /** 播放一段 rawfile 音频；path 为空则停止当前播放器并返回 null。 */
  private async playRawAudio(path: string | undefined, loop: boolean,
    current: media.AVPlayer | null): Promise<media.AVPlayer | null> {
    await this.stopAndRelease(current);
    if (path === undefined || path.length === 0) {
      return null;
    }
    try {
      const context = getContext(this) as common.UIAbilityContext;
      const fd = await context.resourceManager.getRawFd(path);
      const player: media.AVPlayer = await media.createAVPlayer();
      player.fdSrc = fd;
      player.loop = loop;
      await player.prepare();
      await player.play();
      return player;
    } catch (e) {
      // 音频缺失或播放失败不影响剧情，静默回退纯文字
      return null;
    }
  }

  private setupNodeMedia(): void {
    const m = this.node.media;
    if (this.bgmOn) {
      this.playRawAudio(m?.backgroundMusic, true, this.bgmPlayer).then((p: media.AVPlayer | null) => {
        this.bgmPlayer = p;
      });
    } else {
      this.stopAndRelease(this.bgmPlayer);
    }
    if (this.sfxOn) {
      this.playRawAudio(m?.ambientAudio, true, this.ambientPlayer).then((p: media.AVPlayer | null) => {
        this.ambientPlayer = p;
      });
      this.playRawAudio(m?.voiceAudio, false, this.voicePlayer).then((p: media.AVPlayer | null) => {
        this.voicePlayer = p;
      });
    } else {
      this.stopAndRelease(this.ambientPlayer);
      this.stopAndRelease(this.voicePlayer);
    }
  }

  /** 进入新节点时启动逐字显示；不在剧情页时直接显示全文 */
  private startTyping(): void {
    this.clearTypeTimer();
    this.setupNodeMedia();
    this.fullText = this.bodyText();
    if (this.screen !== 'game' || this.fullText.length === 0) {
      this.shownText = this.fullText;
      this.typing = false;
      return;
    }
    this.shownText = '';
    this.typing = true;
    this.typeTimer = setInterval(() => {
      const nextLength: number = Math.min(this.shownText.length + TYPE_STEP, this.fullText.length);
      this.shownText = this.fullText.substring(0, nextLength);
      if (nextLength >= this.fullText.length) {
        this.clearTypeTimer();
        this.typing = false;
      }
    }, TYPE_INTERVAL);
  }

  /** 点击正文直接显示全文 */
  private revealAll(): void {
    if (!this.typing) {
      return;
    }
    this.clearTypeTimer();
    this.shownText = this.fullText;
    this.typing = false;
  }

  private humanityWord(): string {
    const h: number = this.state.humanity;
    if (h <= 25) {
      return '熄灭';
    }
    if (h <= 45) {
      return '麻木';
    }
    if (h >= 85) {
      return '未熄灭';
    }
    return '尚存';
  }

  private humanityColor(): string {
    const h: number = this.state.humanity;
    if (h <= 25) {
      return C_EMBER_TEXT;
    }
    if (h <= 45) {
      return '#C9A16A';
    }
    if (h >= 85) {
      return C_GOLD_LIGHT;
    }
    return C_SUB;
  }

  private humanityDesc(): string {
    const h: number = this.state.humanity;
    if (h <= 25) {
      return '决策几乎完全按数字计算。你已经很少把他们当作“人”。';
    }
    if (h <= 45) {
      return '开始麻木。被划掉的名字，越来越像统计表上的一行。';
    }
    if (h >= 85) {
      return '仍然燃烧。你愿意为具体的个体，付出具体的代价。';
    }
    return '尚存。你在代价和底线之间反复权衡，还没有彻底滑下去。';
  }

  private totalSacrifice(): number {
    let sum: number = 0;
    for (let i = 0; i < this.state.history.length; i++) {
      const delta: number = this.state.history[i].populationDelta;
      if (delta < 0) {
        sum += -delta;
      }
    }
    return sum;
  }

  private totalConsumed(): number {
    let sum: number = 0;
    for (let i = 0; i < this.state.history.length; i++) {
      const delta: number = this.state.history[i].resourceDelta;
      if (delta < 0) {
        sum += -delta;
      }
    }
    return sum;
  }

  private protectCount(): number {
    return this.state.protectCount;
  }

  private deltaLine(entry: HistoryEntry): string {
    const r: string = entry.resourceDelta === 0 ? '±0' : `${entry.resourceDelta}`;
    const p: string = entry.populationDelta === 0 ? '±0' : `${entry.populationDelta}`;
    return `根基 ${r}　人口 ${p}　→　${entry.resourceAfter} / ${entry.populationAfter}`;
  }

  build() {
    Stack() {
      if (this.sceneImage() !== undefined) {
        Image(this.sceneImage() as ResourceStr)
          .width('100%')
          .height('100%')
          .objectFit(ImageFit.Cover)
          .scale({ x: this.bgScale, y: this.bgScale })
      } else {
        Column()
          .width('100%')
          .height('100%')
          .linearGradient({ angle: 168, colors: this.bgColors() })
      }

      if (this.sceneImage() !== undefined) {
        Column()
          .width('100%')
          .height('100%')
          .linearGradient({ angle: 180, colors: [['#00000000', 0.0], ['#00000073', 1.0]] })
      }

      if (!this.ready) {
        this.loadingView()
      } else if (this.screen === 'home') {
        this.homeScreen()
      } else if (this.screen === 'battle') {
        this.battleScreen()
      } else {
        this.gameView()
      }

      // 章节转场层（幕切换时大字标题淡入淡出）
      if (this.chapterFlash.length > 0) {
        Column() {
          Text(this.chapterFlash)
            .fontSize(30)
            .fontWeight(FontWeight.Bold)
            .fontColor(C_TEXT)
            .letterSpacing(4)
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .backgroundColor('#B3000000')
        .transition(TransitionEffect.OPACITY.animation({ duration: 500 }))
      }

      // 数值变化飘字层（仅游戏进行中，短暂浮起后消失）
      if (this.screen === 'game' && this.floaters.length > 0) {
        Column({ space: 6 }) {
          ForEach(this.floaters, (f: Floater) => {
            Text(`${f.label} ${f.delta > 0 ? '+' : ''}${f.delta}`)
              .fontSize(15)
              .fontWeight(FontWeight.Bold)
              .fontColor(f.delta > 0 ? C_TEAL : C_EMBER_TEXT)
              .transition(TransitionEffect.OPACITY
                .combine(TransitionEffect.translate({ y: 24 }))
                .animation({ duration: 500, curve: Curve.EaseOut }))
          }, (f: Floater) => f.id.toString())
        }
        .alignItems(HorizontalAlign.End)
        .position({ right: 24, top: 52 })
        .hitTestBehavior(HitTestMode.Transparent)
      }

      if (this.showArchive) {
        this.archiveView()
      }

      if (this.showSettings) {
        this.settingsView()
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(C_BG_BOTTOM)
    .onAreaChange((oldValue: Area, newValue: Area) => {
      this.wide = Number(newValue.width) > Number(newValue.height);
    })
  }

  @Builder
  loadingView() {
    Column({ space: 12 }) {
      LoadingProgress()
        .width(34)
        .height(34)
        .color(C_GOLD)
      Text('正在接入幻境……')
        .fontSize(12)
        .fontColor(C_SUB)
        .letterSpacing(1)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }

  @Builder
  homeScreen() {
    HomeView({
      wide: this.wide,
      saveAvailable: this.saveAvailable,
      saveSummary: this.saveSummary,
      onNew: () => {
        this.confirmNewGame();
      },
      onContinue: () => {
        this.continueGame();
      },
      onArchive: () => {
        this.archiveTab = 0;
        this.showArchive = true;
      },
      onSettings: () => {
        this.showSettings = true;
      }
    })
  }

  @Builder
  battleScreen() {
    BattleView({
      initialStability: this.battleStability,
      onFinish: (result: BattleResult) => {
        this.finishBattle(result);
      }
    })
  }

  @Builder
  gameView() {
    Column() {
      this.headerBar()

      if (this.wide) {
        Row({ space: 8 }) {
          this.sidePanel()

          Scroll() {
            Column({ space: 12 }) {
              this.dialogueCard()
              if (this.isEnding()) {
                this.endingCard()
              } else {
                this.choiceList()
                Text('代价不会提前显示，只会由幻境在结果里留下证据。')
                  .fontSize(10)
                  .fontColor('#8E8471')
                  .width('100%')
                  .textAlign(TextAlign.Center)
                  .padding({ top: 2 })
              }
            }
            .width('100%')
            .padding({ left: 4, right: 16, top: 10, bottom: 24 })
          }
          .layoutWeight(1)
          .height('100%')
          .scrollBar(BarState.Auto)
          .align(Alignment.Top)
        }
        .layoutWeight(1)
        .width('100%')
        .alignItems(VerticalAlign.Top)
      } else {
        this.resourceSection()

        if (this.bodySignal().length > 0) {
          Text(this.bodySignal())
            .fontSize(10)
            .fontColor(C_EMBER_TEXT)
            .width('100%')
            .textAlign(TextAlign.Center)
            .padding({ left: 16, right: 16, top: 6 })
        }

        if (this.popDanger() || this.empathyCrisis() || this.resDanger()) {
          this.alertBanner()
        }

        Scroll() {
          Column({ space: 12 }) {
            this.dialogueCard()
            if (this.isEnding()) {
              this.endingCard()
            } else {
              this.choiceList()
              Text('代价不会提前显示，只会由幻境在结果里留下证据。')
                .fontSize(10)
                .fontColor('#8E8471')
                .width('100%')
                .textAlign(TextAlign.Center)
                .padding({ top: 2 })
            }
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 12, bottom: 30 })
        }
        .layoutWeight(1)
        .scrollBar(BarState.Off)
        .width('100%')
      }
    }
    .width('100%')
    .height('100%')
    .constraintSize({ maxWidth: 720 })
    .alignItems(HorizontalAlign.Center)
    .padding({ top: 10 })
  }

  /** 横屏左栏：常驻的场景背景、公开数值与隐藏状态 */
  @Builder
  sidePanel() {
    Scroll() {
      Column({ space: 8 }) {
        Text('幻境观测')
          .fontSize(9)
          .fontColor(C_SUB)
          .letterSpacing(2)

        this.sceneBackdrop()

        Text(this.node.scene)
          .fontSize(10)
          .fontColor(C_GOLD)
          .width('100%')

        Column({ space: 8 }) {
          ResourceBar({
            labelText: '文明根基',
            value: this.state.resource,
            barColor: C_GOLD,
            danger: this.resDanger()
          })
          ResourceBar({
            labelText: '虚拟人口',
            value: this.state.population,
            barColor: C_TEAL,
            danger: this.popDanger()
          })
        }
        .width('100%')

        Column({ space: 2 }) {
          this.sideStat('人性', this.humanityWord(), this.humanityColor())
          this.sideStat('树神根系', `${this.state.rootStability}`, C_GOLD)
          this.sideStat('自我认同', `${this.state.selfTrust}`, C_PLUM)
        }
        .width('100%')

        if (this.bodySignal().length > 0) {
          Text(this.bodySignal())
            .fontSize(9)
            .fontColor(C_EMBER_TEXT)
            .lineHeight(15)
            .width('100%')
        }

        if (this.empathyCrisis() || this.resDanger()) {
          Row({ space: 6 }) {
            if (this.empathyCrisis()) {
              this.sideBadge('共情危机', C_EMBER_TEXT)
            }
            if (this.resDanger()) {
              this.sideBadge('根基见底', '#D8A98F')
            }
          }
          .width('100%')
        }
      }
      .width('100%')
      .padding({ left: 16, right: 6, top: 10, bottom: 16 })
      .alignItems(HorizontalAlign.Start)
    }
    .width('34%')
    .constraintSize({ maxWidth: 320 })
    .height('100%')
    .scrollBar(BarState.Auto)
    .align(Alignment.Top)
  }

  @Builder
  sceneBackdrop() {
    Stack() {
      if (this.sceneImage() !== undefined) {
        Image(this.sceneImage() as ResourceStr)
          .width('100%')
          .height('100%')
          .objectFit(ImageFit.Cover)
          .backgroundColor('#0B0703')
      } else {
        Column()
          .width('100%')
          .height('100%')
          .linearGradient({ angle: 150, colors: this.sceneGradient() })
      }

      if (this.sceneImage() === undefined) {
        Column()
          .width(72)
          .height(72)
          .borderRadius(36)
          .border({ width: 1, color: '#4A3A22' })
        Column()
          .width(48)
          .height(48)
          .borderRadius(24)
          .border({ width: 1, color: '#6A5124' })
        Text('树')
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .fontColor(C_GOLD_LIGHT)
          .opacity(0.9)
      }
    }
    .width('100%')
    .height(72)
    .borderRadius(10)
    .border({ width: 1, color: C_LINE })
    .clip(true)
    .alignContent(Alignment.Center)
  }

  @Builder
  sideStat(label: string, value: string, color: string) {
    Column() {
      Row() {
        Text(label)
          .fontSize(9)
          .fontColor(C_SUB)
        Blank()
        Text(value)
          .fontSize(11)
          .fontColor(color)
      }
      .width('100%')
      .padding({ top: 3, bottom: 3 })

      Divider().color('#241C13')
    }
    .width('100%')
  }

  @Builder
  sideBadge(label: string, color: string) {
    Text(label)
      .fontSize(9)
      .fontColor(color)
      .padding({ left: 6, right: 6, top: 2, bottom: 2 })
      .borderRadius(3)
      .border({ width: 1, color: color })
  }

  private sceneGradient(): Array<[ResourceColor, number]> {
    if (this.isRedScene()) {
      return [['#2E0F08', 0.0], ['#140706', 1.0]];
    }
    return [['#2A2013', 0.0], ['#0B0703', 1.0]];
  }

  /** 当前节点是否配置了场景背景图；未配置时 sceneBackdrop 回退渐变占位 */
  private sceneImage(): ResourceStr | undefined {
    if (this.node.media === undefined) {
      return undefined;
    }
    return this.node.media.backgroundImage;
  }

  @Builder
  resourceSection() {
    Column({ space: 9 }) {
      ResourceBar({
        labelText: '文明根基',
        value: this.state.resource,
        barColor: C_GOLD,
        danger: this.resDanger()
      })
      ResourceBar({
        labelText: '虚拟人口',
        value: this.state.population,
        barColor: C_TEAL,
        danger: this.popDanger()
      })
    }
    .padding({ left: 16, right: 16, top: 8, bottom: 2 })
  }

  @Builder
  headerBar() {
    Row({ space: 8 }) {
      Column({ space: 3 }) {
        Text('守护大树')
          .fontSize(17)
          .fontWeight(FontWeight.Bold)
          .fontColor(C_TEXT)
          .letterSpacing(1)
        Text('文明生存 · 抉择推演')
          .fontSize(9)
          .fontColor('#8E8471')
      }
      .alignItems(HorizontalAlign.Start)

      Blank()

      if (this.saveTip.length > 0) {
        Text(this.saveTip)
          .fontSize(9)
          .fontColor(C_GOLD)
          .margin({ right: 2 })
      }

      Button('档案')
        .fontSize(11)
        .fontColor(C_GOLD_LIGHT)
        .backgroundColor('#1A140D')
        .borderRadius(13)
        .height(28)
        .padding({ left: 12, right: 12 })
        .border({ width: 1, color: C_LINE })
        .onClick(() => {
          this.archiveTab = 0;
          this.showArchive = true;
        })

      Button('菜单')
        .fontSize(11)
        .fontColor(C_SUB)
        .backgroundColor('#14100B')
        .borderRadius(13)
        .height(28)
        .padding({ left: 12, right: 12 })
        .border({ width: 1, color: '#2A2118' })
        .onClick(() => {
          this.goHome();
        })
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 4, bottom: 6 })
  }

  @Builder
  alertBanner() {
    Column({ space: 6 }) {
      if (this.empathyCrisis()) {
        Row({ space: 8 }) {
          Text('崩坏')
            .fontSize(9)
            .fontColor(C_EMBER_TEXT)
            .padding({ left: 6, right: 6, top: 2, bottom: 2 })
            .borderRadius(3)
            .border({ width: 1, color: '#6E2A22' })
          Text('你心里的共情面已经接近崩溃。你开始把自己看作屠夫，而不是守护者。')
            .fontSize(10)
            .fontColor('#E0A99E')
            .layoutWeight(1)
            .lineHeight(15)
        }
        .width('100%')
        .padding(9)
        .borderRadius(8)
        .backgroundColor('#33110E')
        .border({ width: 1, color: '#5C2224' })
      }
      if (this.resDanger()) {
        Row({ space: 8 }) {
          Text('断代')
            .fontSize(9)
            .fontColor('#E0AE72')
            .padding({ left: 6, right: 6, top: 2, bottom: 2 })
            .borderRadius(3)
            .border({ width: 1, color: '#6B4A1F' })
          Text('文明根基见底。下一轮灾难到来时，将没有东西可以支撑。')
            .fontSize(10)
            .fontColor('#D8B98D')
            .layoutWeight(1)
            .lineHeight(15)
        }
        .width('100%')
        .padding(9)
        .borderRadius(8)
        .backgroundColor('#2B2010')
        .border({ width: 1, color: '#5E441C' })
      }
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 8, bottom: 2 })
  }

  @Builder
  dialogueCard() {
    Column() {
      Row({ space: 10 }) {
        Stack() {
          Text(this.avatarText())
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.avatarMuted() ? '#8E8471' : this.speakerColor())
        }
        .width(34)
        .height(34)
        .borderRadius(17)
        .backgroundColor(this.avatarColor())
        .border({ width: 1, color: this.avatarMuted() ? '#6E2A22' : C_LINE })

        Column({ space: 2 }) {
          Text(this.node.speaker)
            .fontSize(13)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.speakerColor())
          if (!this.wide) {
            Text(this.node.scene)
              .fontSize(9)
              .fontColor('#8E8471')
          }
        }
        .alignItems(HorizontalAlign.Start)

        Blank()

        if (this.node.deltaText.length > 0) {
          Text(this.node.deltaText)
            .fontSize(9)
            .fontColor(C_GOLD)
            .textAlign(TextAlign.End)
        }
      }
      .width('100%')

      Text(this.node.title)
        .fontSize(19)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.isEnding() ? this.endingColor() : C_TEXT)
        .width('100%')
        .margin({ top: 13 })

      if (this.node.epigraph.length > 0) {
        Column({ space: 3 }) {
          Text(this.node.epigraph)
            .fontSize(12)
            .fontColor(C_GOLD_LIGHT)
            .fontStyle(FontStyle.Italic)
            .lineHeight(19)
            .width('100%')
          Text(this.node.epigraphSource)
            .fontSize(9)
            .fontColor(C_SUB)
            .width('100%')
        }
        .width('100%')
        .margin({ top: 8 })
        .padding({ left: 10 })
        .border({ width: { left: 2 }, color: C_LINE })
      }

      Text(this.typing ? this.shownText + '▍' : this.shownText)
        .fontSize(15)
        .lineHeight(26)
        .fontColor(C_TEXT)
        .width('100%')
        .margin({ top: 9 })
        .onClick(() => {
          this.revealAll();
        })

      if (this.typing) {
        Text('轻触正文可立即显示')
          .fontSize(9)
          .fontColor('#5A4F42')
          .width('100%')
          .textAlign(TextAlign.End)
          .margin({ top: 6 })
      }
    }
    .width('100%')
    .padding(16)
    .borderRadius(10)
    .backgroundColor(C_CARD)
    .border({ width: 1, color: this.isEnding() ? this.endingColor() : C_LINE })
  }

  @Builder
  choiceList() {
    Column({ space: 9 }) {
      if (this.node.id === 'unknown') {
        Button('剧情数据缺失，返回主菜单')
          .fontSize(13)
          .fontColor('#17110A')
          .backgroundColor(C_GOLD)
          .borderRadius(8)
          .height(44)
          .width('100%')
          .onClick(() => {
            this.goHome();
          })
      } else {
        ForEach(this.node.choices, (item: Choice, index: number) => {
          this.choiceButton(item, index)
        }, (item: Choice) => `${item.nextId}_${item.label}`)
      }
    }
    .width('100%')
  }

  @Builder
  choiceButton(item: Choice, index: number) {
    Row({ space: 12 }) {
      Stack() {
        Text(`${index + 1}`)
          .fontSize(10)
          .fontColor(C_GOLD)
      }
      .width(21)
      .height(21)
      .borderRadius(11)
      .backgroundColor('#1A140D')
      .border({ width: 1, color: C_LINE })

      Column({ space: 5 }) {
        if (item.voice.length > 0) {
          Text(item.voice)
            .fontSize(9)
            .fontColor(this.voiceColor(item.voice))
            .padding({ left: 6, right: 6, top: 1, bottom: 1 })
            .borderRadius(7)
            .border({ width: 1, color: this.voiceColor(item.voice) })
        }

        Text(item.label)
          .fontSize(14)
          .fontColor(C_TEXT)
          .lineHeight(21)
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .padding({ left: 12, right: 14, top: 13, bottom: 13 })
    .borderRadius(8)
    .backgroundColor('#E615110C')
    .border({ width: 1, color: '#3A2E22' })
    .hoverEffect(HoverEffect.Highlight)
    .onClick(() => {
      this.choose(item);
    })
  }

  @Builder
  endingCard() {
    Column({ space: 12 }) {
      Row() {
        Text('实验结论')
          .fontSize(10)
          .fontColor(C_SUB)
          .letterSpacing(1)
        Blank()
        Text(endingName(this.node.endingKind))
          .fontSize(12)
          .fontColor(this.endingColor())
      }
      .width('100%')

      Row({ space: 9 }) {
        this.statBox('文明根基', `${this.state.resource}`, this.resDanger() ? C_EMBER_TEXT : C_GOLD)
        this.statBox('虚拟人口', `${this.state.population}`, this.popDanger() ? C_EMBER_TEXT : C_TEAL)
      }
      .width('100%')

      Row({ space: 9 }) {
        this.statBox('总牺牲人口', `${this.totalSacrifice()}`, '#D8A98F')
        this.statBox('总消耗根基', `${this.totalConsumed()}`, '#C9A16A')
      }
      .width('100%')

      Row({ space: 9 }) {
        this.statBox('保人决策', `${this.protectCount()} 次`, C_TEAL)
        this.statBox('人性状态', this.humanityWord(), this.humanityColor())
      }
      .width('100%')

      Row({ space: 9 }) {
        this.statBox('树神根系', `${this.state.rootStability}`, C_GOLD)
        this.statBox('自我认同', `${this.state.selfTrust}`, C_PLUM)
      }
      .width('100%')

      Column({ space: 4 }) {
        Text('人格倾向')
          .fontSize(10)
          .fontColor(C_SUB)
          .letterSpacing(1)
        Text(voiceLine(this.state.history))
          .fontSize(12)
          .fontColor(C_GOLD_LIGHT)
        Text(dominantVoice(this.state.history).length > 0 ?
          `主导声音：${dominantVoice(this.state.history)}` : '主导声音：尚未成形')
          .fontSize(10)
          .fontColor(C_PLUM)
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      if (this.node.endingKind !== 'redeem') {
        Column({ space: 5 }) {
          Text('通往救赎的条件')
            .fontSize(10)
            .fontColor(C_SUB)
            .letterSpacing(1)
          ForEach(revealChecks(this.state), (item: CheckItem) => {
            this.checkRow(item)
          }, (item: CheckItem) => item.label)
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
      }

      Divider().color(C_LINE)

      Column({ space: 2 }) {
        Text('决策轨迹')
          .fontSize(10)
          .fontColor(C_SUB)
          .letterSpacing(1)
          .width('100%')
          .margin({ bottom: 4 })
        ForEach(this.state.history, (entry: HistoryEntry, index: number) => {
          this.timelineRow(entry, index)
        }, (entry: HistoryEntry, index: number) => `${index}_${entry.title}_${entry.decision}`)
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      Row({ space: 9 }) {
        Button('重新开始实验')
          .fontSize(12)
          .fontColor('#17110A')
          .backgroundColor(C_GOLD)
          .borderRadius(8)
          .height(44)
          .layoutWeight(1)
          .onClick(() => {
            this.confirmRestart();
          })
        Button('返回主菜单')
          .fontSize(12)
          .fontColor(C_TEXT)
          .backgroundColor('#1A140D')
          .borderRadius(8)
          .height(44)
          .layoutWeight(1)
          .border({ width: 1, color: C_LINE })
          .onClick(() => {
            this.goHome();
          })
      }
      .width('100%')
      .margin({ top: 4 })
    }
    .width('100%')
    .padding(16)
    .borderRadius(10)
    .backgroundColor('#17110B')
    .border({ width: 1, color: this.endingColor() })
  }

  @Builder
  statBox(label: string, value: string, color: string) {
    Column({ space: 4 }) {
      Text(label)
        .fontSize(9)
        .fontColor(C_SUB)
      Text(value)
        .fontSize(22)
        .fontWeight(FontWeight.Bold)
        .fontColor(color)
    }
    .layoutWeight(1)
    .alignItems(HorizontalAlign.Start)
    .padding(11)
    .borderRadius(6)
    .backgroundColor(C_CARD_SOLID)
    .border({ width: 1, color: '#2A2118' })
  }

  @Builder
  checkRow(item: CheckItem) {
    Row({ space: 8 }) {
      Text(item.ok ? '✓' : '×')
        .fontSize(11)
        .fontColor(item.ok ? C_TEAL : '#5A4F42')
        .width(12)
      Text(item.label)
        .fontSize(11)
        .fontColor(item.ok ? '#C9B99C' : '#5A4F42')
    }
    .width('100%')
  }

  @Builder
  timelineRow(entry: HistoryEntry, index: number) {
    Row({ space: 10 }) {
      Column() {
        Text('')
          .width(6)
          .height(6)
          .borderRadius(3)
          .backgroundColor(index === this.state.history.length - 1 ? C_GOLD : '#4A3B2A')
      }
      .width(11)
      .alignItems(HorizontalAlign.Center)

      Column({ space: 3 }) {
        Text(entry.title)
          .fontSize(9)
          .fontColor('#8E8471')
        Text(entry.decision)
          .fontSize(12)
          .fontColor(C_TEXT)
          .lineHeight(18)
        Text(this.deltaLine(entry))
          .fontSize(9)
          .fontColor('#9C8A6A')
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
    }
    .width('100%')
    .padding({ top: 7, bottom: 7 })
    .border({ width: { bottom: 1 }, color: '#241C14' })
  }

  @Builder
  archiveView() {
    Column() {
      Column({ space: 11 }) {
        Row() {
          Column({ space: 3 }) {
            Text('实验档案')
              .fontSize(17)
              .fontWeight(FontWeight.Bold)
              .fontColor(C_TEXT)
              .letterSpacing(1)
            Text('每一次取舍都会留在这里')
              .fontSize(9)
              .fontColor('#8E8471')
          }
          .alignItems(HorizontalAlign.Start)

          Blank()

          Button('关闭')
            .fontSize(11)
            .fontColor(C_GOLD_LIGHT)
            .backgroundColor('#1A140D')
            .borderRadius(13)
            .height(28)
            .padding({ left: 12, right: 12 })
            .border({ width: 1, color: C_LINE })
            .onClick(() => {
              this.showArchive = false;
            })
        }
        .width('100%')

        Row({ space: 5 }) {
          this.tabChip('决策轨迹', 0)
          this.tabChip('实验日志', 1)
          this.tabChip('命运轨迹', 2)
          this.tabChip('人物档案', 3)
          this.tabChip('角色状态', 4)
          this.tabChip('装备', 5)
          this.tabChip('结局图鉴', 6)
        }
        .width('100%')

        Divider().color('#2A2118')

        if (this.archiveTab === 0) {
          this.historyTab()
        } else if (this.archiveTab === 1) {
          this.logTab()
        } else if (this.archiveTab === 2) {
          FateMapView({
            stance: this.state.stance,
            flags: this.state.flags,
            history: this.state.history,
            protectCount: this.state.protectCount,
            humanity: this.state.humanity,
            rootStability: this.state.rootStability
          })
        } else if (this.archiveTab === 3) {
          CharacterArchiveView({
            relCarpenter: this.state.relCarpenter,
            relGirl: this.state.relGirl,
            relSoldier: this.state.relSoldier,
            flags: this.state.flags,
            protectCount: this.state.protectCount
          })
        } else if (this.archiveTab === 5) {
          ArmorView({
            stance: this.state.stance,
            protectCount: this.state.protectCount,
            humanity: this.state.humanity,
            rootStability: this.state.rootStability,
            history: this.state.history
          })
        } else if (this.archiveTab === 6) {
          this.endingGalleryTab()
        } else {
          this.characterTab()
        }

        Row({ space: 9 }) {
          Button('重新开始')
            .fontSize(12)
            .fontColor(C_EMBER_TEXT)
            .backgroundColor('#22120F')
            .borderRadius(8)
            .height(40)
            .layoutWeight(1)
            .border({ width: 1, color: '#4A2A2C' })
            .onClick(() => {
              this.confirmRestart();
            })
          Button(this.screen === 'home' ? '返回主菜单' : '继续实验')
            .fontSize(12)
            .fontColor('#17110A')
            .backgroundColor(C_GOLD)
            .borderRadius(8)
            .height(40)
            .layoutWeight(1)
            .onClick(() => {
              this.showArchive = false;
              if (this.screen === 'game' && this.saveAvailable) {
                this.screen = 'game';
              } else {
                this.screen = 'home';
              }
            })
        }
        .width('100%')
      }
      .width('90%')
      .height('86%')
      .constraintSize({ maxWidth: 720 })
      .padding(16)
      .borderRadius(12)
      .backgroundColor('#120E09')
      .border({ width: 1, color: C_LINE })
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#CC05040A')
    .justifyContent(FlexAlign.Center)
  }

  @Builder
  endingGalleryTab() {
    Column({ space: 8 }) {
      Text('已解锁结局跨周目保留；未解锁以「？？？」隐藏。')
        .fontSize(10)
        .fontColor('#8E8471')
        .width('100%')

      Scroll() {
        Column({ space: 8 }) {
          ForEach(this.endingGalleryList(), (e: EndingGalleryItem) => {
            this.endingGalleryCard(e)
          }, (e: EndingGalleryItem) => e.kind)
        }
        .width('100%')
      }
      .layoutWeight(1)
      .scrollBar(BarState.Auto)
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  endingGalleryCard(e: EndingGalleryItem) {
    Row({ space: 10 }) {
      Text(this.isEndingUnlocked(e.kind) ? '●' : '○')
        .fontSize(12)
        .fontColor(this.isEndingUnlocked(e.kind) ? C_GOLD : '#5A4F42')
      Column({ space: 3 }) {
        Text(this.isEndingUnlocked(e.kind) ? e.name : '？？？')
          .fontSize(14)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.isEndingUnlocked(e.kind) ? C_TEXT : '#5A4F42')
        Text(this.isEndingUnlocked(e.kind) ? e.desc : '尚未抵达这条时间线')
          .fontSize(10)
          .fontColor(this.isEndingUnlocked(e.kind) ? '#8E8471' : '#5A4F42')
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
    }
    .width('100%')
    .padding(10)
    .borderRadius(8)
    .backgroundColor(this.isEndingUnlocked(e.kind) ? '#1C241F' : '#15120C')
    .border({ width: 1, color: this.isEndingUnlocked(e.kind) ? C_GOLD_LIGHT : '#2A2118' })
  }

  @Builder
  tabChip(label: string, index: number) {
    Text(label)
      .fontSize(10)
      .fontColor(this.archiveTab === index ? '#17110A' : C_SUB)
      .textAlign(TextAlign.Center)
      .layoutWeight(1)
      .maxLines(1)
      .padding({ top: 7, bottom: 7 })
      .borderRadius(6)
      .backgroundColor(this.archiveTab === index ? C_GOLD : '#191309')
      .border({ width: 1, color: this.archiveTab === index ? C_GOLD_LIGHT : '#2A2118' })
      .onClick(() => {
        this.archiveTab = index;
      })
  }

  @Builder
  historyTab() {
    Column() {
      Row({ space: 9 }) {
        this.statBox('文明根基', `${this.state.resource}`, C_GOLD)
        this.statBox('虚拟人口', `${this.state.population}`, C_TEAL)
      }
      .width('100%')

      if (this.state.history.length === 0) {
        Column() {
          Text('尚无记录。实验还没有开始。')
            .fontSize(11)
            .fontColor('#8E8471')
        }
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
        .width('100%')
      } else {
        Scroll() {
          Column() {
            ForEach(this.state.history, (entry: HistoryEntry, index: number) => {
              this.timelineRow(entry, index)
            }, (entry: HistoryEntry, index: number) => `${index}_${entry.title}_${entry.decision}`)
          }
          .width('100%')
        }
        .layoutWeight(1)
        .scrollBar(BarState.Off)
        .width('100%')
        .margin({ top: 8 })
      }
    }
    .layoutWeight(1)
    .width('100%')
  }

  @Builder
  logTab() {
    Scroll() {
      Column({ space: 9 }) {
        ForEach(experimentLogs(this.state.history.length), (entry: ExperimentLogEntry) => {
          Column({ space: 5 }) {
            Row({ space: 8 }) {
              Text(`记录 ${entry.code}`)
                .fontSize(9)
                .fontColor(entry.unlocked ? C_GOLD : '#5B5348')
              Text(entry.title)
                .fontSize(12)
                .fontWeight(FontWeight.Medium)
                .fontColor(entry.unlocked ? C_TEXT : '#5B5348')
              Blank()
              if (!entry.unlocked) {
                Text('未解锁')
                  .fontSize(9)
                  .fontColor('#5B5348')
              }
            }
            .width('100%')

            Text(entry.unlocked ? entry.content : '继续推进实验，才能读取这一段记录。')
              .fontSize(11)
              .lineHeight(18)
              .fontColor(entry.unlocked ? '#B9AC97' : '#5B5348')
              .width('100%')
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
          .padding(12)
          .borderRadius(6)
          .backgroundColor(entry.unlocked ? '#17110B' : '#0E0B07')
          .border({ width: 1, color: entry.unlocked ? '#3A2E22' : '#221B13' })
        }, (entry: ExperimentLogEntry) => entry.code)
      }
      .width('100%')
    }
    .layoutWeight(1)
    .scrollBar(BarState.Off)
    .width('100%')
  }

  @Builder
  characterTab() {
    Scroll() {
      Column({ space: 12 }) {
        Row() {
          Text('人性（隐藏变量）')
            .fontSize(10)
            .fontColor(C_SUB)
            .letterSpacing(1)
          Blank()
          Text(this.humanityWord())
            .fontSize(12)
            .fontColor(this.humanityColor())
        }
        .width('100%')

        Text(this.humanityDesc())
          .fontSize(11)
          .lineHeight(18)
          .fontColor('#B9AC97')
          .width('100%')

        Row({ space: 9 }) {
          this.statBox('树神根系', `${this.state.rootStability}`, C_GOLD)
          this.statBox('自我认同', `${this.state.selfTrust}`, C_PLUM)
        }
        .width('100%')

        Divider().color('#2A2118')

        CharacterStatusRow({
          population: this.state.population,
          resource: this.state.resource,
          humanity: this.state.humanity,
          selfTrust: this.state.selfTrust,
          nodeId: this.state.nodeId,
          doubt: this.state.flags.indexOf('yuan_doubt') >= 0,
          planDig: this.state.flags.indexOf('plan_dig') >= 0
        })

        Text('角色状态只影响叙事呈现，不会直接改变数值。')
          .fontSize(9)
          .fontColor('#5B5348')
          .width('100%')
          .textAlign(TextAlign.Center)
          .margin({ top: 4 })
      }
      .width('100%')
    }
    .layoutWeight(1)
    .scrollBar(BarState.Off)
    .width('100%')
  }

  @Builder
  settingsView() {
    Column() {
      Column({ space: 14 }) {
        Row() {
          Text('设置')
            .fontSize(17)
            .fontWeight(FontWeight.Bold)
            .fontColor(C_TEXT)
            .letterSpacing(1)
          Blank()
          Button('关闭')
            .fontSize(11)
            .fontColor(C_GOLD_LIGHT)
            .backgroundColor('#1A140D')
            .borderRadius(13)
            .height(28)
            .padding({ left: 12, right: 12 })
            .border({ width: 1, color: C_LINE })
            .onClick(() => {
              this.showSettings = false;
            })
        }
        .width('100%')

        Column({ space: 6 }) {
          Text('本地存档')
            .fontSize(11)
            .fontColor(C_SUB)
          Text(this.saveAvailable ? this.saveSummary : '暂无存档。开始新实验后会自动保存。')
            .fontSize(12)
            .fontColor(C_TEXT)
            .lineHeight(19)
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
        .padding(14)
        .borderRadius(8)
        .backgroundColor(C_CARD_SOLID)
        .border({ width: 1, color: '#2A2118' })

        Button('清除本地存档')
          .fontSize(12)
          .fontColor(C_EMBER_TEXT)
          .backgroundColor('#22120F')
          .borderRadius(8)
          .height(42)
          .width('100%')
          .border({ width: 1, color: '#4A2A2C' })
          .onClick(() => {
            this.confirmClearSave();
          })

        Column({ space: 10 }) {
          Text('音频')
            .fontSize(11)
            .fontColor(C_SUB)
          Row() {
            Text('背景音乐')
              .fontSize(12)
              .fontColor(C_TEXT)
            Blank()
            Toggle({ type: ToggleType.Switch, isOn: this.bgmOn })
              .onChange((isOn: boolean) => {
                this.bgmOn = isOn;
                if (!isOn) {
                  this.stopAndRelease(this.bgmPlayer);
                } else {
                  this.setupNodeMedia();
                }
              })
          }
          .width('100%')
          Row() {
            Text('环境音 / 配音')
              .fontSize(12)
              .fontColor(C_TEXT)
            Blank()
            Toggle({ type: ToggleType.Switch, isOn: this.sfxOn })
              .onChange((isOn: boolean) => {
                this.sfxOn = isOn;
                if (!isOn) {
                  this.stopAndRelease(this.ambientPlayer);
                  this.stopAndRelease(this.voicePlayer);
                } else {
                  this.setupNodeMedia();
                }
              })
          }
          .width('100%')
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
        .padding(14)
        .borderRadius(8)
        .backgroundColor(C_CARD_SOLID)
        .border({ width: 1, color: '#2A2118' })

        Divider().color('#2A2118')

        Column({ space: 5 }) {
          Text('关于')
            .fontSize(11)
            .fontColor(C_SUB)
          Text('《守护大树》')
            .fontSize(13)
            .fontColor(C_TEXT)
          Text('HarmonyOS · ArkTS ｜ 版本 1.0.0')
            .fontSize(10)
            .fontColor('#8A8070')
          Text('数据持久化：Preferences ｜ 数值系统：资源 / 人口 / 隐藏人性')
            .fontSize(10)
            .fontColor('#8A8070')
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)

        Button('返回')
          .fontSize(12)
          .fontColor('#17110A')
          .backgroundColor(C_GOLD)
          .borderRadius(8)
          .height(42)
          .width('100%')
          .onClick(() => {
            this.showSettings = false;
          })
      }
      .width('88%')
      .constraintSize({ maxWidth: 720, maxHeight: '88%' })
      .padding(16)
      .borderRadius(12)
      .backgroundColor('#120E09')
      .border({ width: 1, color: C_LINE })
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#CC05040A')
    .justifyContent(FlexAlign.Center)
  }
}
