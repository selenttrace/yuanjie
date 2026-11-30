import { Choice, SceneMedia, StoryNode, makeFlagText, makeNode } from './GameTypes';

/**
 * 《守护大树》单主角互动推演剧本。
 * 序章 + 五幕（共六幕），三处真分支：饥荒后的危机、矿脉、树神部署。
 * 出场主体：沈垣（唯一主角）、系统（幻境播报）、内心（自我对话）。
 *
 * 文本原则：克制、冷峻、有画面感。靠动作、五感、具体物件与对话推进，
 * 不靠形容词、说教与「不是……而是……」式的对仗总结。系统只提供信息，不替玩家下道德判断。
 *
 * 贯穿意象：
 *  - 木鸟：尚未完成的希望。
 *  - 木牌：被数字掩盖的具体生命。
 *  - 粮仓钥匙：掌握生存资源的权力。
 *  - 树根：文明赖以生存、却又被文明消耗的基础。
 *  - 名单：把活人变成数字的那支笔。
 *
 * ── 图片 / 音频如何接入 ────────────────────────────────
 * 每个节点已具备 media?: SceneMedia 字段，界面渲染层会自动：
 *  - 有 backgroundImage 时显示横版场景图，缺失时回退渐变占位；
 *  - 有 backgroundMusic / ambientAudio / voiceAudio 时进入播放接入点（Index.ets 的 setupNodeMedia）。
 *
 * 素材建议目录（放入后引用 $r('app.media.xxx') 即可）：
 *   entry/src/main/resources/base/media/story/   场景图（webp）
 *   entry/src/main/resources/base/media/audio/bgm|ambient|voice/   音频
 *
 * 示例（素材就绪后，在对应节点补一行即可）：
 *   crisis1.media = {
 *     backgroundImage: $r('app.media.story_famine'),
 *     ambientAudio: $r('app.media.ambient_wind')
 *   };
 * 没有素材的节点保持 media 为 undefined，不影响现有纯文字流程。
 */
/** 按场景类型返回对应背景图；无匹配时返回 undefined（回退纯文字渐变） */
function mediaFor(kind: string): SceneMedia | undefined {
  // 音频约定：文件放 entry/src/main/resources/rawfile/audio/ 下，
  // 这里填相对路径即可。文件缺失时界面自动回退纯文字，不会报错。
  if (kind === 'prologue' || kind === 'famine') {
    return {
      backgroundImage: $r('app.media.story_prologue'),
      ambientAudio: 'audio/ambient_wind.wav'
    };
  }
  if (kind === 'mine') {
    return {
      backgroundImage: $r('app.media.story_mine'),
      backgroundMusic: 'audio/bgm_mine.mp3',
      ambientAudio: 'audio/ambient_pick.wav'
    };
  }
  if (kind === 'underground' || kind === 'tree') {
    return {
      backgroundImage: $r('app.media.story_underground'),
      backgroundMusic: 'audio/bgm_tree.mp3'
    };
  }
  if (kind === 'battle') {
    return {
      backgroundImage: $r('app.media.story_battle'),
      backgroundMusic: 'audio/bgm_battle.mp3',
      ambientAudio: 'audio/ambient_drum.wav'
    };
  }
  if (kind === 'ending_wipe') {
    return { backgroundImage: $r('app.media.ending_wipe'), backgroundMusic: 'audio/bgm_ending.mp3' };
  }
  if (kind === 'ending_true') {
    return { backgroundImage: $r('app.media.ending_true'), backgroundMusic: 'audio/bgm_ending.mp3' };
  }
  if (kind === 'ending_redeem') {
    return { backgroundImage: $r('app.media.ending_redeem'), backgroundMusic: 'audio/bgm_ending.mp3' };
  }
  if (kind === 'ending_alienation') {
    return { backgroundImage: $r('app.media.ending_alienation'), backgroundMusic: 'audio/bgm_ending.mp3' };
  }
  return undefined;
}

function buildStory(): StoryNode[] {
  const nodes: StoryNode[] = [];

  // ── 序章 ─────────────────────────────────────────────
  const prologue1 = makeNode('prologue_1', '系统', '序章 ｜ 白房间', '前置询问',
    '你醒来的时候，分不清自己是站着，还是躺着。' +
    '\n\n' +
    '四周没有墙。脚下没有影子。' +
    '\n\n' +
    '你试着向前走了一步，鞋底却没有发出任何声音。' +
    '\n\n' +
    '你低头看了看自己的手。掌心有一道旧伤，伤口已经结痂。你记得这道伤是怎么来的，却想不起自己为什么会在这里。' +
    '\n\n' +
    '一个声音从四面八方传来。' +
    '\n\n' +
    '「实验对象，意识确认。」' +
    '\n\n' +
    '「请回答一个问题。」' +
    '\n\n' +
    '白色的空间里，浮现出一行字。' +
    '\n\n' +
    '「如果人类注定会重复自己的错误，你还认为他们值得被拯救吗？」' +
    '\n\n' +
    '「他们会争夺资源，会背叛同伴，会为了活下去牺牲别人。」' +
    '\n\n' +
    '「他们会忘记曾经承诺过的事情。」' +
    '\n\n' +
    '「甚至在获得第二次机会之后，仍然可能做出同样的选择。」' +
    '\n\n' +
    '停顿了几秒。' +
    '\n\n' +
    '「你仍然愿意拯救他们吗？」'
  );
  prologue1.choices = [
    new Choice('「值得。即使他们会犯错，也不应该因此被放弃。」', 'prologue_a', 0, 0, 'yuan_belief',
      '回答：人类值得被拯救', 0, 0, false, '共情', 0, 0, 0, 'belief'),
    new Choice('「不值得救赎。犯下的错误，应该由他们自己承担。」', 'prologue_b', 0, 0, 'yuan_doubt',
      '回答：人类不值得被救赎', 0, 0, false, '怀疑', 0, 0, 0, 'doubt')
  ];
  nodes.push(prologue1);

  const prologueA = makeNode('prologue_a', '系统', '序章 ｜ 白房间', '值得',
    '「值得。」' +
    '\n\n' +
    '你回答得很快。' +
    '\n\n' +
    '说完之后，你才意识到自己已经很久没有认真想过这个问题了。' +
    '\n\n' +
    '白色的空间里浮现出两行字：' +
    '\n\n' +
    '「回答已记录。」' +
    '\n\n' +
    '「请记住你的答案。接下来的每一次牺牲，都将成为对它的检验。」' +
    '\n\n' +
    '你面前出现一道门。门后传来风声，还有很远很远的钟声。' +
    '\n\n' +
    '你伸手推开了门。'
  );
  prologueA.choices = [new Choice('走进门后', 'world_intro', 0, 0, '', '')];
  nodes.push(prologueA);

  const prologueB = makeNode('prologue_b', '系统', '序章 ｜ 白房间', '不值得救赎',
    '「不值得救赎。」' +
    '\n\n' +
    '你看着那行字。' +
    '\n\n' +
    '「如果他们一次又一次把错误留给别人承担，为什么还要有人替他们收拾残局？」' +
    '\n\n' +
    '白色的空间安静下来。' +
    '\n\n' +
    '许久，那个声音才再次响起。' +
    '\n\n' +
    '「回答已记录。」' +
    '\n\n' +
    '「请记住你的答案。接下来的每一次牺牲，都将成为对它的检验。」' +
    '\n\n' +
    '你面前出现一道门。门后传来风声，还有很远很远的钟声。' +
    '\n\n' +
    '你伸手推开了门。'
  );
  prologueB.choices = [new Choice('走进门后', 'world_intro', 0, 0, '', '')];
  nodes.push(prologueB);

  const worldIntro = makeNode('world_intro', '系统', '幻境 ｜ 第一日', '实验规则',
    '你睁开眼。' +
    '\n\n' +
    '先闻到的是柴火味，然后是潮湿的泥土味。你躺在一条窄路旁，身下的草叶沾着露水。远处有人敲打铁器，声音隔着山谷传来，一下，又一下。' +
    '\n\n' +
    '这里有十几处聚落。屋顶冒着炊烟，田地沿着坡面铺开。一个孩子从木桥上跑过，桥板翘起，又重重落下。' +
    '\n\n' +
    '桥边坐着一位老人。' +
    '\n\n' +
    '他低着头，手里握着小刀，正在削一只木鸟。鸟身已经有了形状，一侧翅膀刻得细致，另一侧还留着粗糙的木茬。' +
    '\n\n' +
    '老人察觉到你的视线，把木鸟收进掌心。' +
    '\n\n' +
    '「新来的？」' +
    '\n\n' +
    '你还没回答，几行文字便浮现在视野边缘。' +
    '\n\n' +
    '「居民具有独立记忆与情感。」' +
    '\n\n' +
    '「居民会记得参与者的决定。」' +
    '\n\n' +
    '「资源与人口存在冲突。实验将持续推进。」' +
    '\n\n' +
    '最后一行字停留得更久。' +
    '\n\n' +
    '「另有一项指标不对参与者公开。」' +
    '\n\n' +
    '文字消失。' +
    '\n\n' +
    '你低头看见自己的手。掌心有一道旧伤，和你记忆中的位置相同。' +
    '\n\n' +
    '系统再次提示：' +
    '\n\n' +
    '「文明根基：100。」' +
    '\n\n' +
    '「虚拟人口：100。」' +
    '\n\n' +
    '老人把木鸟放回膝上，继续削刻。' +
    '\n\n' +
    '「要是没别的事，别挡着路。孩子们还要从这里过。」' +
    '\n\n' +
    '你站起身。山谷另一头传来钟声。' +
    '\n\n' +
    '第一轮危机开始了。'
  );
  worldIntro.choices = [new Choice('开始第一轮危机', 'crisis1_famine', 0, 0, '', '')];
  nodes.push(worldIntro);

  // ── 第一幕：饥荒 ─────────────────────────────────────
  const crisis1 = makeNode('crisis1_famine', '系统', '第一幕 ｜ 饥荒', '半仓粮',
    '雪下了一整夜。' +
    '\n\n' +
    '清晨，你推开门，积雪已经没过膝盖。田里的苗全倒了。你蹲下去扒开积雪，指尖触到冻硬的泥土，没摸到一点绿色。' +
    '\n\n' +
    '粮仓的锁是昨天换的。' +
    '\n\n' +
    '新锁，钥匙在你身上。' +
    '\n\n' +
    '仓门打开后，里面只剩半仓粮。粮粒混着糠，颜色发灰。你抓起一把，细碎的谷壳从指缝间漏下去。' +
    '\n\n' +
    '负责记账的士兵把账册递给你。' +
    '\n\n' +
    '「按现在的存量，所有人最多撑三天。」' +
    '\n\n' +
    '他停了一下。' +
    '\n\n' +
    '「如果只供一半人，或许能撑到开春。」' +
    '\n\n' +
    '门外站着很多人。没人敲门，也没人催促。一个女人把孩子裹在旧棉被里，孩子的鞋尖已经湿透。队伍最后面，有人把空碗抱在胸前。' +
    '\n\n' +
    '你看向粮仓里的存粮。' +
    '\n\n' +
    '又看向门外的人。' +
    '\n\n' +
    '他们都在等你开口。'
  );
  crisis1.epigraph = '民为贵，社稷次之，君为轻。';
  crisis1.epigraphSource = '《孟子·尽心下》';
  crisis1.choices = [
    new Choice('开仓。「所有人都进来，先给孩子。」', 'c1_people', -30, 0, '',
      '第1轮：开仓放粮，保住全部人口', 5, 5, true, '共情', 10, 15, -5),
    new Choice('关仓。「从明天起，口粮减半。名单由我来划。」', 'c1_resource', 0, -20, 'closed_granary',
      '第1轮：削减口粮，牺牲两成人口', -18, -14, false, '理性', -10, -8, 8)
  ];
  nodes.push(crisis1);

  const c1People = makeNode('c1_people', '内心', '第一幕 ｜ 饥荒', '门轴',
    '仓门的门轴冻住了。' +
    '\n\n' +
    '你和两个士兵抵住门板，肩膀几乎被木刺扎进衣服里，才把门推开。门外的人没有立刻往里挤。排在最前面的老人侧过身，把孩子先送到队伍前面。' +
    '\n\n' +
    '有人把一块冻硬的饼递给你。' +
    '\n\n' +
    '饼只有半个巴掌大，边缘缺了一角。' +
    '\n\n' +
    '「拿着吧。」那人说。' +
    '\n\n' +
    '你没有接。他便把饼放在门边，转身去领粮。' +
    '\n\n' +
    '一整天，粮仓没有关过门。' +
    '\n\n' +
    '傍晚，仓底露了出来。扫帚扫过木板，发出干涩的摩擦声。你让人重新清点存粮，又亲自算了一遍。' +
    '\n\n' +
    '纸上写了三次。' +
    '\n\n' +
    '结果都一样。' +
    '\n\n' +
    '士兵问：「明天怎么办？」' +
    '\n\n' +
    '你没有回答。' +
    '\n\n' +
    '门外的人群正在散去。有人把领到的粮分成几份，装进不同的布袋。那个递饼的人走得很慢，走到桥边时，回头看了你一眼。'
  );
  c1People.deltaText = '文明根基 −30　｜　虚拟人口 ±0';
  c1People.choices = [new Choice('继续', 'crisis2_grab', 0, 0, '', '')];
  c1People.flagTexts = [makeFlagText('yuan_doubt',
    '你注意到一件事：系统只给了两条路，却把「撑到下一轮」当成了默认前提。\n这个前提，是谁定的？')];
  nodes.push(c1People);

  const c1Resource = makeNode('c1_resource', '内心', '第一幕 ｜ 饥荒', '名单',
    '名单摊在桌上。' +
    '\n\n' +
    '灯芯烧得太短，火苗一阵阵缩小。你按士兵报上来的家庭人数和存粮情况，逐行核对。每划掉一个名字，笔尖都会在纸上留下一个小小的墨团。' +
    '\n\n' +
    '门外有人哭。' +
    '\n\n' +
    '第一天，哭声没有停过。第二天，声音少了一些。第三天夜里，外面只剩风刮过门板的声音。' +
    '\n\n' +
    '天亮后，士兵来报：聚落外发现了十七具遗体。' +
    '\n\n' +
    '你跟着他走到雪地里。有人已经用旧布盖住了他们的脸。负责清点的人念到第十七个时，停了一下。' +
    '\n\n' +
    '你让他继续。' +
    '\n\n' +
    '他没有继续，只把记录板递了过来。' +
    '\n\n' +
    '名单上空出了十七行。墨迹还没干透。' +
    '\n\n' +
    '夜里有人来敲门。' +
    '\n\n' +
    '三下，很轻。' +
    '\n\n' +
    '你坐在桌边，没有起身。'
  );
  c1Resource.deltaText = '文明根基 ±0　｜　虚拟人口 −20';
  c1Resource.choices = [new Choice('继续', 'crisis2_escape', 0, 0, '', '')];
  c1Resource.flagTexts = [makeFlagText('yuan_doubt',
    '你盯着那份名单看了很久。\n被划掉的名字，笔迹都一样——是你自己写的。')];
  nodes.push(c1Resource);

  // ── 真分岔一：开仓线 → 抢粮 ──────────────────────────
  const crisis2Grab = makeNode('crisis2_grab', '系统', '第二幕 ｜ 抢粮', '火把',
    '开仓的消息传到了山谷外。' +
    '\n\n' +
    '第三天夜里，几十个人举着火把来到仓前。他们拿着锄头和木棍，有人连鞋都没穿齐。火光照见他们脸上的冻伤，也照见他们身后空着的粮袋。' +
    '\n\n' +
    '为首的人站在火光边缘。' +
    '\n\n' +
    '「听说你们还有粮。」' +
    '\n\n' +
    '他说完，身后的人往前挪了一步。有人盯着仓门，有人盯着你身后的士兵。' +
    '\n\n' +
    '仓里的粮已经不够分。再拿出去，明天就会有人断粮。' +
    '\n\n' +
    '一个年轻士兵握紧了长枪。' +
    '\n\n' +
    '「长官，要不要先把他们赶开？」' +
    '\n\n' +
    '火把上的松脂滴下来，落在雪里，冒起一缕白烟。' +
    '\n\n' +
    '你知道，今晚的决定不会只留在今晚。'
  );
  crisis2Grab.choices = [
    new Choice('分粮。「卸两袋给他们，让他们走。」', 'c2_share', -25, 0, '',
      '抢粮：分出粮食，保住所有人', 8, 6, true, '共情', 5, 5, -8),
    new Choice('守粮。「抄家伙，别让他们近仓门。」', 'c2_defend', 0, -10, 'fought_back',
      '抢粮：动手守粮，击退抢粮者', -12, -10, false, '理性', -5, -5, 10)
  ];
  nodes.push(crisis2Grab);

  const c2Share = makeNode('c2_share', '内心', '第二幕 ｜ 抢粮', '两袋粮',
    '你让人搬出两袋粮。' +
    '\n\n' +
    '对方没有马上接。他解开袋口，伸手摸了摸里面的粮粒，又把袋口重新扎好。' +
    '\n\n' +
    '「够了。」他说。' +
    '\n\n' +
    '他朝你弯了一下腰。身后的人也跟着低下头。没人说感谢的话，只有搬粮时粗重的喘息声。' +
    '\n\n' +
    '一个孩子蹲在地上，把漏出来的几粒粮捡起来，放进母亲手心。' +
    '\n\n' +
    '火把一支支远去。最后一支拐过山路，光便消失了。' +
    '\n\n' +
    '你回到仓里。' +
    '\n\n' +
    '地上留下两道拖拽的痕迹，像两条浅沟。负责清点的士兵报出剩余数量，你让他再算一遍。' +
    '\n\n' +
    '他算完，把账册合上。' +
    '\n\n' +
    '「明天会更难。」'
  );
  c2Share.deltaText = '文明根基 −25　｜　虚拟人口 ±0';
  c2Share.choices = [new Choice('继续', 'interlude_names', 0, 0, '', '')];
  nodes.push(c2Share);

  const c2Defend = makeNode('c2_defend', '内心', '第二幕 ｜ 抢粮', '棍棒',
    '第一声惨叫从仓门左侧传来。' +
    '\n\n' +
    '火把倒在雪地里，照见几双踩乱的脚。有人挥起木棍，有人抱着粮袋不肯松手。你听见棍棒落下的闷响，也听见有人喊「别打了」。' +
    '\n\n' +
    '一个人跌倒在门槛边，手还抓着粮袋的绳子。' +
    '\n\n' +
    '士兵把他拖开。另一个人冲上来，被枪柄撞倒在雪地里。' +
    '\n\n' +
    '天亮时，仓门上的木板裂了一块。雪地里有一片暗色，已经冻住。' +
    '\n\n' +
    '来人把尸体拖走了。拖到路口时，其中一个人回头看了一眼，没有再往前。' +
    '\n\n' +
    '粮还在仓里。' +
    '\n\n' +
    '你清点库存。报数的士兵念得很快，你让他重念了一遍。' +
    '\n\n' +
    '他念完后，低声说：「他们也是饿急了。」' +
    '\n\n' +
    '你没有接话。'
  );
  c2Defend.deltaText = '文明根基 ±0　｜　虚拟人口 −10';
  c2Defend.choices = [new Choice('继续', 'interlude_names', 0, 0, '', '')];
  c2Defend.flagTexts = [makeFlagText('yuan_doubt',
    '你想起开仓那天，那个把饼塞进你手里的人。\n今天你把棍棒挥向了另一群同样饿的人。区别只是，他们不在你的名单上。')];
  nodes.push(c2Defend);

  // ── 真分岔一：削减线 → 逃亡 ──────────────────────────
  const crisis2Escape = makeNode('crisis2_escape', '系统', '第二幕 ｜ 逃亡', '栅栏',
    '半夜，外圈栅栏响了几声。' +
    '\n\n' +
    '守夜的人举灯过去，看见十几个人正往外翻。有人背着铺盖，有人抱着锅，还有个女人把孩子裹在胸前。孩子醒着，却没有哭。' +
    '\n\n' +
    '他们都是名单上被削减口粮的人。' +
    '\n\n' +
    '山那边有没有粮，谁也不知道。留下来会怎样，他们已经知道了。' +
    '\n\n' +
    '一个年轻人踩空，摔进雪里。他爬起来，先把怀里的小包护住，才伸手去拉身边的人。' +
    '\n\n' +
    '守夜的士兵没有立刻拦。他回头看你，手放在刀柄上。' +
    '\n\n' +
    '「长官，怎么办？」' +
    '\n\n' +
    '风把火把吹得摇晃起来。'
  );
  crisis2Escape.epigraph = '己所不欲，勿施于人。';
  crisis2Escape.epigraphSource = '《论语·卫灵公》';
  crisis2Escape.choices = [
    new Choice('放走。「别拦。让他们走。」', 'c2_letgo', 0, -15, '',
      '逃亡：放走逃亡者，任他们自寻活路', 3, 2, false, '共情', 0, 3, -10),
    new Choice('抓回。「拦下来，一个都不许走。」', 'c2_hunt', -5, -5, 'hunted',
      '逃亡：派人抓回逃亡者', -18, -14, false, '理性', 0, -8, 10)
  ];
  nodes.push(crisis2Escape);

  const c2Letgo = makeNode('c2_letgo', '内心', '第二幕 ｜ 逃亡', '走进雪里',
    '你抬了抬手。' +
    '\n\n' +
    '守夜的人把栅栏旁的木桩挪开，留出一道窄口。那些人一个接一个钻出去，脚步很快，没人回头。' +
    '\n\n' +
    '抱孩子的女人走到外面时停了一下。' +
    '\n\n' +
    '她看着你，像是想说什么。最后，她只是把孩子往怀里拢紧，转身走进雪里。' +
    '\n\n' +
    '你站在原地，直到最后一个人的背影消失。' +
    '\n\n' +
    '雪落下来，很快盖住了脚印。' +
    '\n\n' +
    '回到屋里，你把名单翻到最后一页。空着的地方不多了。'
  );
  c2Letgo.deltaText = '文明根基 ±0　｜　虚拟人口 −15';
  c2Letgo.choices = [new Choice('继续', 'interlude_names', 0, 0, '', '')];
  nodes.push(c2Letgo);

  const c2Hunt = makeNode('c2_hunt', '内心', '第二幕 ｜ 逃亡', '绳子',
    '追出去的人带回九个。' +
    '\n\n' +
    '他们的手被绳子绑在身前，衣服上沾着雪和泥。抱孩子的女人走在最后，孩子哭得喘不上气。' +
    '\n\n' +
    '你让人把他们重新登记。负责记录的士兵问：「写回原来的位置吗？」' +
    '\n\n' +
    '你看着名单。那几行字已经被划过一次。' +
    '\n\n' +
    '女人抬头看你。她没有求饶，只把孩子抱得更紧。' +
    '\n\n' +
    '最后，纸上多了两个字：' +
    '\n\n' +
    '「在逃。」' +
    '\n\n' +
    '第二天，栅栏又加高了一截。夜里巡逻的人换了两班。' +
    '\n\n' +
    '士兵把新排好的巡逻表交给你。表格很整齐，每个人的名字都写在格子里。'
  );
  c2Hunt.deltaText = '文明根基 −5　｜　虚拟人口 −5';
  c2Hunt.choices = [new Choice('继续', 'interlude_names', 0, 0, '', '')];
  c2Hunt.flagTexts = [makeFlagText('yuan_doubt',
    '你数了一下：加高栅栏、加派人手、追捕，花的粮比放他们走还多。\n你不是在保资源。你是在保「必须有人听你的」。')];
  nodes.push(c2Hunt);

  // ── 第二幕：名字与数字 ───────────────────────────────
  const interlude = makeNode('interlude_names', '内心', '第二幕 ｜ 名字', '木牌',
    '聚落空了。' +
    '\n\n' +
    '灶膛里还留着一点余温，锅底粘着半圈干掉的粥。门槛边放着一只木头小鸟，左边的翅膀已经刻好，右边还留着几道刀痕。' +
    '\n\n' +
    '你认出它是桥边那位老人做的。' +
    '\n\n' +
    '正屋里摆着一排木牌。每块牌子上都有名字。刻字的人手不稳，有几个字刻错了，旁边又补了一刀。最下面那块牌子上写着：' +
    '\n\n' +
    '「我们曾经活过。」' +
    '\n\n' +
    '你拿起一块。木牌被很多人摸过，边角已经发亮。' +
    '\n\n' +
    '桌上摊着你带来的记录本。纸页很薄，风一吹就翻过去。上面记着人口、粮食、损耗和剩余。' +
    '\n\n' +
    '你把木牌放在记录本旁边。' +
    '\n\n' +
    '一边是名字，一边是数字。' +
    '\n\n' +
    '它们都在记录同一群人。'
  );
  interlude.choices = [
    new Choice('把名字一个一个记进本子。名字不能就这么没了。', 'crisis3_mine',
      0, 0, 'names', '幕间：记住了他们的名字', 12, 10, false, '共情', 8, 5, 0),
    new Choice('把木牌码齐，只记下总数。', 'crisis3_mine',
      0, 0, 'numbers', '幕间：只记得数字', -18, -14, false, '理性', -8, 0, 0)
  ];
  interlude.flagTexts = [
    makeFlagText('closed_granary',
      '有个老人认出了你：「那年冬天，是你们关上了粮仓。」\n他没有骂你，只是把这句话说了出来。'),
    makeFlagText('hunted',
      '一个女人盯着你看了很久：「我记得你。是你把我们抓回来的。」\n她怀里的孩子已经会走路了。')
  ];
  nodes.push(interlude);

  // ── 第三幕：矿脉 ─────────────────────────────────────
  const crisis3 = makeNode('crisis3_mine', '系统', '第三幕 ｜ 矿脉', '裂缝',
    '第四年，矿脉见底。' +
    '\n\n' +
    '矿灯照过去，岩壁上只剩一道道空槽。矿工用铁钎敲了几下，回声从深处传回来，空得不像石头。' +
    '\n\n' +
    '最深处出现了一条裂缝。' +
    '\n\n' +
    '缝隙不宽，却一直有风往外吹。你把手贴上去，石壁冰凉，风里带着湿土味。' +
    '\n\n' +
    '一个老矿工蹲下来，把耳朵贴近岩面。' +
    '\n\n' +
    '「下面是空的。」' +
    '\n\n' +
    '「你怎么知道？」' +
    '\n\n' +
    '他敲了敲石壁。' +
    '\n\n' +
    '「石头不会这样回声。」' +
    '\n\n' +
    '另一个矿工说，这条裂缝可能通向树神的根。没人能确定。过去几年，矿区一直在向下扩展，山谷里的水却越来越少。' +
    '\n\n' +
    '话音刚落，脚下传来一声轻响。' +
    '\n\n' +
    '不是落石。' +
    '\n\n' +
    '更像有什么东西在很远的地方折了一下。' +
    '\n\n' +
    '矿工们看着你，等你决定还要不要继续挖。'
  );
  crisis3.choices = [
    new Choice('封矿。「地底下有东西，别再动了。」', 'c3_ground', -30, 0, 'protect_vein',
      '第3轮：停止开采，倾尽储备换粮', 8, 5, true, '共情', 5, 0, 0),
    new Choice('深挖。「挖到水漫上来为止。」', 'c3_underground', 15, -15, 'earth_broken',
      '第3轮：深挖地脉，牺牲一成半矿工', -15, -12, false, '理性', -5, 0, 0)
  ];
  nodes.push(crisis3);

  // ── 真分岔二：地上线 ─────────────────────────────────
  const c3Ground = makeNode('c3_ground', '内心', '第三幕 ｜ 地上', '自救',
    '矿封了。' +
    '\n\n' +
    '第二天清早，坡地上多了几道浅沟。有人拿木板做水槽，有人把旧铁器敲成农具。铁匠铺里传出敲打声，打出来的不是刀，是一把窄口犁。' +
    '\n\n' +
    '老人们围着田地商量分水。争了几句，有人拿树枝在泥地上重新画线。一个年轻人蹲在旁边记下每一户能分到的水量。' +
    '\n\n' +
    '没人来问你该怎么办。' +
    '\n\n' +
    '你走过去时，他们停了一下。' +
    '\n\n' +
    '「这块地以前归东边那几户。」老人指着地上的线，「今年水少，得重新分。」' +
    '\n\n' +
    '他没有问你同不同意。' +
    '\n\n' +
    '傍晚，你经过铁匠铺。那把犁已经装好了木柄，靠在门边，柄上还留着新削的木屑。' +
    '\n\n' +
    '你忽然发现，已经有一段时间没人向你报告每天的口粮了。'
  );
  c3Ground.epigraph = '君者，舟也；庶人者，水也。水则载舟，水则覆舟。';
  c3Ground.epigraphSource = '《荀子·王制》';
  c3Ground.deltaText = '文明根基 −30　｜　虚拟人口 ±0';
  c3Ground.choices = [
    new Choice('把指挥权交出去。「田怎么分，你们自己定。」', 'last_night', 0, 0, 'self_rule',
      '地上线：让居民自己组织自救', 5, 5, true, '共情', 5, 0, -8),
    new Choice('收回来统一调配。「自救太慢，按我的来。」', 'last_night', 10, 0, '',
      '地上线：收回指挥权统一调配', -8, -6, false, '理性', 0, 0, 8)
  ];
  nodes.push(c3Ground);

  // ── 真分岔二：地底线 ─────────────────────────────────
  const c3Underground = makeNode('c3_underground', '内心', '第三幕 ｜ 地底', '空腔',
    '你沿着裂缝往下走。' +
    '\n\n' +
    '越往深处，风越湿。矿灯照见岩壁上的水痕，也照见几处被根须撑开的裂口。脚下有水，踩上去时会发出很轻的声响。' +
    '\n\n' +
    '前面忽然空了。' +
    '\n\n' +
    '你停在一处巨大空腔的边缘。灯光照不到顶，水声从脚下传来。抬起头，无数根须穿过岩层，垂向黑暗深处。' +
    '\n\n' +
    '有些根须粗得需要几个人合抱。表皮泛着微弱的光，光一明一暗，间隔很慢。' +
    '\n\n' +
    '你伸手碰了一下。' +
    '\n\n' +
    '根须微微收紧，掌心传来一阵温热。' +
    '\n\n' +
    '你低头看脚下。水沿着根须滴落，汇进石缝，再流向山谷深处。' +
    '\n\n' +
    '它们没有扎进土里。' +
    '\n\n' +
    '它们悬在空腔上方，托着整座山谷。' +
    '\n\n' +
    '你忽然明白，矿工挖开的不只是矿脉。每一次向下开采，都可能碰到这些根。' +
    '\n\n' +
    '你把手缩回来。' +
    '\n\n' +
    '根须仍在轻轻起伏，像某种巨大生物沉睡时的呼吸。' +
    '\n\n' +
    '你不知道它是否知道你在这里。'
  );
  c3Underground.deltaText = '文明根基 +15　｜　虚拟人口 −15';
  c3Underground.choices = [
    new Choice('继续深入。总得看清这地方到底是什么。', 'last_night', 0, 0, 'deep_truth',
      '地底线：继续深入地底寻找真相', 3, 0, false, '怀疑'),
    new Choice('退回地面。「现在不是时候。」', 'last_night', 0, 0, '',
      '地底线：退回地面，先保防线', 0, 0, false, '理性')
  ];
  c3Underground.flagTexts = [makeFlagText('yuan_doubt',
    '你伸手碰了碰最近的一条根须。它是温的，有节律地轻轻跳。\n像脉搏。\n你把手缩回来，忽然不敢确定，这东西到底是树，还是别的什么。')];
  nodes.push(c3Underground);

  // ── 第四幕：最后的树神 ───────────────────────────────
  const lastNight = makeNode('last_night', '内心', '第四幕 ｜ 前夜', '最后一个光点',
    '地图上只剩一个光点。' +
    '\n\n' +
    '你走到树下时，天已经黑了。树皮上的光沿着纹路缓慢移动，经过一处伤口时停了一瞬，又继续向上。' +
    '\n\n' +
    '树根露在地面上。你靠着其中一条坐下，隔着衣服也能感觉到它的温度。' +
    '\n\n' +
    '远处有人在磨刀。磨刀石一下一下擦过刀刃，声音很轻。' +
    '\n\n' +
    '你看见有人把水分给伤员，有人检查城墙，有人坐在火堆边缝补破损的护腕。没有人说话，偶尔有人咳嗽。' +
    '\n\n' +
    '系统提示：' +
    '\n\n' +
    '「该区域为幻境核心。」' +
    '\n\n' +
    '「核心停止运行后，参与者将失去意识。」' +
    '\n\n' +
    '你看着树冠。它遮住了半边天空。' +
    '\n\n' +
    '「如果树倒了呢？」你问。' +
    '\n\n' +
    '系统没有回答。' +
    '\n\n' +
    '你摸到口袋里的木头小鸟。翅膀仍然没有削完，粗糙的木茬抵着指腹。' +
    '\n\n' +
    '你想起老人坐在桥边的样子。他削得很慢，每削几下，就会停下来看看形状。' +
    '\n\n' +
    '你把木鸟握在掌心。' +
    '\n\n' +
    '天快亮了。'
  );
  lastNight.choices = [new Choice('天亮', 'finale_brief', 0, 0, '', '')];
  lastNight.flagTexts = [
    makeFlagText('names',
      '你从口袋里摸出那只没削完翅膀的木头小鸟。它被体温焐得很暖。\n你没有让任何人看见。'),
    makeFlagText('numbers',
      '你在心里默算：还能守七十三个小时。\n再往下，你算不出来了。'),
    makeFlagText('deep_truth',
      '你想起地底那个空腔，和头顶密密麻麻的根须。\n也许这场仗从一开始，就不是你以为的那样。')
  ];
  nodes.push(lastNight);

  const finale = makeNode('finale_brief', '系统', '第四幕 ｜ 保卫树神', '三分钟与九十分钟',
    '敌军分成三路，正朝大树推进。' +
    '\n\n' +
    '系统将战场数据列在你面前：' +
    '\n\n' +
    '「敌方主要目标：树神。」' +
    '\n\n' +
    '「普通弓箭与刀剑无法破坏树干。」' +
    '\n\n' +
    '「敌方首领持有锯斧。无人阻拦时，预计三分钟可使树干断裂。」' +
    '\n\n' +
    '「首领腹部存在红色弱点。命中后可短暂定身，无法造成致命伤害。」' +
    '\n\n' +
    '「清除全部敌军，预计需要九十分钟。」' +
    '\n\n' +
    '你看着那两个时间。' +
    '\n\n' +
    '三分钟。九十分钟。' +
    '\n\n' +
    '一个士兵跑到你面前，护肩上插着半截箭。' +
    '\n\n' +
    '「外围已经接敌。」' +
    '\n\n' +
    '他喘了口气，又问：' +
    '\n\n' +
    '「我们守哪边？」' +
    '\n\n' +
    '树冠上落下一片叶子。它落在你靴边，边缘已经枯黄。' +
    '\n\n' +
    '你必须决定先做什么。'
  );
  finale.choices = [
    new Choice('正面牵制。「我去钉住那个大家伙，你们清小兵。」', 'defense_a', 0, 0, 'plan_yang',
      '终局：正面牵制 BOSS', 0, 0, false, '理性'),
    new Choice('先下树根。「我要先看清，这棵树到底怎么了。」', 'explore_root', -5, -5, 'plan_dig',
      '终局：先下树根探查', 0, 0, false, '怀疑')
  ];
  nodes.push(finale);

  // ── 真分岔三：战斗线 ─────────────────────────────────
  const defenseA = makeNode('defense_a', '内心', '第四幕 ｜ 防线', '红点',
    '你把弓架上校准器，拉满弓弦。' +
    '\n\n' +
    '第一箭擦过首领腹部。第二箭命中红点。' +
    '\n\n' +
    '锯斧停在半空。斧刃离树皮只剩一臂。' +
    '\n\n' +
    '首领发出一声沉闷的吼叫，身体僵住片刻。外围的士兵趁机冲上去，把几名敌人逼离树干。' +
    '\n\n' +
    '第三箭射出去时，你的指尖已经磨破。血顺着弓把往下淌。你用袖口擦了一把，重新搭箭。' +
    '\n\n' +
    '远处，树皮上的光闪了一下。' +
    '\n\n' +
    '脚下的土也跟着动了动。' +
    '\n\n' +
    '有人喊：「树根那边有声音！」' +
    '\n\n' +
    '你没有回头。首领正在恢复行动。'
  );
  defenseA.choices = [
    new Choice('抽调外围守军回防树根。「外圈放掉，先保根。」', 'defense_mid', -10, -15, '',
      '防线：抽兵回防树根', 0, 0, false, '理性'),
    new Choice('维持原防线，死守外围。「一个口子都不能让。」', 'defense_mid', -25, 0, '',
      '防线：死守外围', 0, 0, false, '理性')
  ];
  nodes.push(defenseA);

  const defenseMid = makeNode('defense_mid', '内心', '第四幕 ｜ 防线', '箭壶',
    '第三壶箭空了。' +
    '\n\n' +
    '你伸手去摸第四壶，只摸到一截断箭。身旁的弓手把自己的箭袋递过来，里面也只剩几支。' +
    '\n\n' +
    '有人喊外围出现缺口。另一个人喊树根方向有动静。' +
    '\n\n' +
    '你看见一个士兵把受伤的同伴拖到石墙后，转身又捡起地上的弓。他的手在发抖，搭箭时连续试了两次才扣住弦。' +
    '\n\n' +
    '木牌上的名字从脑海里闪过。' +
    '\n\n' +
    '你想起那些刻歪的字，想起有人为了把名字刻清楚，把木头削薄了一层。' +
    '\n\n' +
    '你也想起那些被划掉的名字。' +
    '\n\n' +
    '这场仗里，每个人都在等你下命令。可你已经不确定，自己还能不能把所有人都带出去。'
  );
  defenseMid.lowPopText = '你低头看自己的手。箭伤、冻疮、还有洗不掉的血。\n你已经想不起来，第一个被你放弃的人，叫什么名字。';
  defenseMid.choices = [
    new Choice('「如果必须有人背这个骂名，那就我来。」', 'defense_late', 0, 0, 'bear',
      '防线：背下所有骂名', 10, 8, false, '承担', 5, 0, 8),
    new Choice('「现在不是问这个的时候。继续射击。」', 'defense_late', 0, 0, 'order',
      '防线：压下疑问，继续射击', -14, -12, false, '压抑', -3, 0, 0)
  ];
  defenseMid.flagTexts = [
    makeFlagText('names', '你想起木牌上那些刻得歪歪扭扭的名字。\n至少这一次，你不想再把谁划掉。')
  ];
  nodes.push(defenseMid);

  const defenseLate = makeNode('defense_late', '系统', '第四幕 ｜ 防线', '七成',
    '树神还立着。' +
    '\n\n' +
    '系统提示接连出现：' +
    '\n\n' +
    '「地脉稳定性下降。」' +
    '\n\n' +
    '「核心根系出现多处断裂。」' +
    '\n\n' +
    '「预计可维持八个回合。」' +
    '\n\n' +
    '「请重新分配防守力量。」' +
    '\n\n' +
    '风从树冠间穿过。几片枯叶落下来，落在你脚边。' +
    '\n\n' +
    '你握紧弓。弓弦上沾着血，已经有些发黏。' +
    '\n\n' +
    '远处传来一声巨响。有人倒下，又有人补上他的位置。' +
    '\n\n' +
    '你看向那棵树。' +
    '\n\n' +
    '它仍然发着光。'
  );
  defenseLate.epigraph = '刑天舞干戚，猛志固常在。';
  defenseLate.epigraphSource = '《读山海经·其十》';
  defenseLate.choices = [new Choice('进入树神防线', 'BATTLE', 0, 0, '', '终局：进入树神防线')];
  nodes.push(defenseLate);

  // ── 真分岔三：探索线 ─────────────────────────────────
  const exploreRoot = makeNode('explore_root', '内心', '第四幕 ｜ 树根之下', '头顶的根',
    '你带着两名弓手钻进裂缝。' +
    '\n\n' +
    '地底比矿洞宽得多。头顶的根须一层压着一层，穿过岩层，向远处延伸。脚下的土很松，靴底踩下去，水便从缝里渗出来。' +
    '\n\n' +
    '上方传来喊杀声。隔着厚厚的岩层，锯斧的声音仍能传下来。' +
    '\n\n' +
    '你走到空腔中央，发现几根主根已经裂开。裂口里没有树液，只有干燥的纤维和碎石。' +
    '\n\n' +
    '其中一根还连着地面。' +
    '\n\n' +
    '它绷得很紧，像一条快要断掉的旧绳。' +
    '\n\n' +
    '你把手放上去。根须的温度比之前低了许多。' +
    '\n\n' +
    '弓手问：「它还能撑多久？」' +
    '\n\n' +
    '你没有回答。' +
    '\n\n' +
    '你想起矿脉深处的裂缝，想起那些被挖空的岩层。也想起树神维持着山谷里的水、土地和防线，却从来没有人问过它究竟要付出什么。' +
    '\n\n' +
    '头顶又传来一声巨响。' +
    '\n\n' +
    '最后那条根正在颤动。'
  );
  exploreRoot.deltaText = '文明根基 −5　｜　虚拟人口 −5';
  exploreRoot.choices = [
    new Choice('砍断最后那条根。「不能让它一直要人填进去。」', 'tree_fall',
      0, 0, 'cut_root', '终局：亲手砍断树根', -8, -8, false, '怀疑'),
    new Choice('抱住树根，用身体撑住它。「多撑一秒是一秒。」', 'tree_fall',
      0, 0, 'root_hold', '终局：抱住树根守到最后', 5, 5, false, '承担')
  ];
  exploreRoot.flagTexts = [makeFlagText('deep_truth',
    '你曾在地底见过这个空腔。那时你就该明白，今天这一幕躲不掉。\n你只是没想到，最后是你自己站在这里。')];
  nodes.push(exploreRoot);

  // ── 第五幕：树倒 ─────────────────────────────────────
  const treeFall = makeNode('tree_fall', '系统', '第五幕 ｜ 树倒', '地底',
    '最后一轮，首领停住了。' +
    '\n\n' +
    '战场上短暂地安静下来。有人喊：' +
    '\n\n' +
    '「挡住了！」' +
    '\n\n' +
    '下一刻，脚下传来一声闷响。' +
    '\n\n' +
    '你扶住岩壁。头顶的灰尘落下来，灯火摇晃。远处传来连续的断裂声，一声接着一声，像整座山里有无数根木梁同时折断。' +
    '\n\n' +
    '树根表面裂开细纹。' +
    '\n\n' +
    '裂纹迅速延伸，越过你头顶，钻进黑暗。' +
    '\n\n' +
    '系统弹出红色警报：' +
    '\n\n' +
    '「核心地脉结构崩溃。」' +
    '\n\n' +
    '你看见那些裂纹里没有光。' +
    '\n\n' +
    '矿脉第一次被挖开时，裂缝里吹出的风也是这样的味道。后来每一次深挖，地面都会轻轻震一下。那些声音没有消失，只是被采矿、争吵和命令盖住了。' +
    '\n\n' +
    '如果你曾经亲手挖开地脉，那些裂缝此刻正沿着旧伤扩散。' +
    '\n\n' +
    '如果你曾经试图守住树根，掌心里仿佛还留着那阵逐渐消失的温度。' +
    '\n\n' +
    '树冠向一侧倾斜。' +
    '\n\n' +
    '有人在上面喊你的名字。' +
    '\n\n' +
    '你想回答，却吸进一口尘土。' +
    '\n\n' +
    '然后，光灭了。' +
    '\n\n' +
    '黑暗持续了很久。' +
    '\n\n' +
    '你听见有人呻吟，有人在呼喊同伴，也有人在寻找还活着的人。远处的战斗并没有立刻结束。' +
    '\n\n' +
    '系统的声音再次响起：' +
    '\n\n' +
    '「核心地脉结构已崩溃。」' +
    '\n\n' +
    '「请清点剩余敌人，继续抵抗。」' +
    '\n\n' +
    '你撑着岩壁站起来。'
  );
  treeFall.lowPopText = '你试图去数倒下的人。数到第三个，你发现自己又在数数字了。';
  treeFall.lowHumanityText = '你发现自己心里第一个念头，不是「有人死了」，而是「力量源没了」。\n这个念头让你恶心。';
  treeFall.choices = [new Choice('清点剩余敌人，继续抵抗', 'AUTO_ENDING', 0, 0, '', '树倒后：继续抵抗')];
  treeFall.flagTexts = [
    makeFlagText('cut_root', '最后那一刀，是你自己砍下去的。\n你不后悔。你只是没想到，它会倒得这么快。'),
    makeFlagText('battle_hold', '你明明已经牵制住了它。你明明已经做到了你能做的一切。'),
    makeFlagText('root_hold', '你抱住了那根树根。它在你怀里裂开的时候，你没有松手。'),
    makeFlagText('plan_dig', '你早就摸到过那个空腔。你早知道地底是空的。'),
    makeFlagText('earth_broken', '那条裂缝，是你亲手让矿工挖出来的。')
  ];
  nodes.push(treeFall);

  // ── 结局 ─────────────────────────────────────────────
  const endAlienation = makeNode('end_alienation', '系统', '结局 ｜ 异化', '守护者的异化',
    '树倒之后，幸存者没有冲上来。' +
    '\n\n' +
    '他们站在废墟另一边，举着一面旗。旗是破布缝的，下面绑着一块木牌。木牌上的字被烟熏黑了，仍能认出几个笔画。' +
    '\n\n' +
    '一个老人走到最前面。' +
    '\n\n' +
    '你认不出他是谁，但他认得你。' +
    '\n\n' +
    '「那年冬天，你说会让所有人活下去。」' +
    '\n\n' +
    '他看了看旗，又看向你。' +
    '\n\n' +
    '「后来每次要少一些人，少的都是我们。」' +
    '\n\n' +
    '他说得很平静。身后的人也没有喊。他们只是站在那里，像是已经把该说的话说完了。' +
    '\n\n' +
    '你想解释。粮食不够，矿脉需要开采，防线必须有人守。每一次决定都有理由，每一次牺牲也都被写进了记录。' +
    '\n\n' +
    '可你忽然想不起，自己上一次认真听一个人说话是什么时候。' +
    '\n\n' +
    '系统记录：' +
    '\n\n' +
    '「实验对象曾多次以人口损失换取秩序稳定。」' +
    '\n\n' +
    '「实验对象对个体生命的关注持续下降。」' +
    '\n\n' +
    '你蹲下去。' +
    '\n\n' +
    '雪水从膝盖渗进衣服。那块木牌就在不远处，你没有伸手去拿。'
  );
  endAlienation.endingKind = 'alienation';
  nodes.push(endAlienation);

  const endWipe = makeNode('end_wipe', '系统', '结局 ｜ 断代', '文明断代',
    '树倒了，力量源随之熄灭。' +
    '\n\n' +
    '你试着重新组织防线。' +
    '\n\n' +
    '仓库空了，武器损毁，能听从命令的人也所剩无几。你让士兵清点还能行动的人，报上来的数字比你预想的更少。' +
    '\n\n' +
    '一个士兵抱来半张弓。' +
    '\n\n' +
    '弓臂裂开，弓弦松垮地垂着。他把弓递给你，像是还在等下一条命令。' +
    '\n\n' +
    '远处的敌军越过废墟。' +
    '\n\n' +
    '你喊了一次集合。' +
    '\n\n' +
    '没有人应声。' +
    '\n\n' +
    '第二次，你喊得更大声。' +
    '\n\n' +
    '仍然没有人应声。' +
    '\n\n' +
    '系统记录：' +
    '\n\n' +
    '「文明延续失败。」' +
    '\n\n' +
    '「资源投入与长期存续目标未能达成。」' +
    '\n\n' +
    '风把地上的纸吹起来。那是旧名单，墨迹被水泡开，名字只剩一团团模糊的黑。' +
    '\n\n' +
    '你追了两步，没能抓住。' +
    '\n\n' +
    '纸页落进泥水里。'
  );
  endWipe.endingKind = 'wipe';
  nodes.push(endWipe);

  const endRedeem = makeNode('end_redeem', '系统', '结局 ｜ 救赎', '人类值得被救赎',
    '废墟里还有人活着。' +
    '\n\n' +
    '你循着咳嗽声找到他。他靠着半截墙，手里攥着一块木牌。木牌上刻着名字，最后一笔很深，像是刻字的人用尽了力气。' +
    '\n\n' +
    '你蹲下来，先检查他的伤口。' +
    '\n\n' +
    '他没有问你为什么回来，只把木牌递给你看。' +
    '\n\n' +
    '你从口袋里拿出那只木头小鸟，放在他身边。' +
    '\n\n' +
    '它的翅膀终于削完了，只是边缘还不够平整。' +
    '\n\n' +
    '那人看了看小鸟，又看了看你。' +
    '\n\n' +
    '「这是给谁的？」' +
    '\n\n' +
    '你没有回答。' +
    '\n\n' +
    '你坐下来，帮他把木牌上的泥擦掉。远处有人在呼喊救援，也有人开始搬开压住道路的木梁。' +
    '\n\n' +
    '系统的声音再次响起：' +
    '\n\n' +
    '「实验即将结束。」' +
    '\n\n' +
    '「请回答最初的问题：人类值得被拯救吗？」' +
    '\n\n' +
    '你看着那块木牌。' +
    '\n\n' +
    '「值得。」' +
    '\n\n' +
    '你停了一下。' +
    '\n\n' +
    '「但不能总让同一批人付账。」' +
    '\n\n' +
    '白色的光从废墟边缘漫上来。' +
    '\n\n' +
    '等它退去时，墙缝里露出一片新绿。'
  );
  endRedeem.endingKind = 'redeem';
  nodes.push(endRedeem);

  const endTrue = makeNode('end_true', '系统', '结局 ｜ 最后的守护者', '最后的守护者',
    '树倒了。' +
    '\n\n' +
    '你没有保住文明，也没能把所有人带出来。' +
    '\n\n' +
    '天亮后，你沿着废墟走了一遍。有人在清理倒塌的木梁，有人在给伤者找水。没有人等你下命令。有人认出了你，却只是点了一下头，随后继续搬运石块。' +
    '\n\n' +
    '你在一块石头旁停下。' +
    '\n\n' +
    '那里压着几块木牌。最上面一块刻着一个名字。字刻得不整齐，最后一笔却很用力。' +
    '\n\n' +
    '你把木牌扶正。' +
    '\n\n' +
    '口袋里的木头小鸟硌着掌心。你坐下来，拿出小刀，把翅膀边缘最后一点毛刺削掉。' +
    '\n\n' +
    '系统问：' +
    '\n\n' +
    '「你找到答案了吗？」' +
    '\n\n' +
    '你没有抬头。' +
    '\n\n' +
    '刀刃刮过木头，落下一小片薄屑。' +
    '\n\n' +
    '「还没有。」' +
    '\n\n' +
    '你把小鸟放在木牌旁边。' +
    '\n\n' +
    '「但我记得他们。」' +
    '\n\n' +
    '风从废墟间穿过。远处有人喊你过去帮忙。' +
    '\n\n' +
    '你站起身，朝声音传来的方向走去。'
  );
  endTrue.endingKind = 'true';
  endTrue.flagTexts = [
    makeFlagText('names',
      '白房间里最后剩下的是那只木头小鸟。\n你把它放在桌上，翅膀终于削完了。'),
    makeFlagText('yuan_doubt',
      '你想起自己一开始问的那个问题。\n现在你知道它没有答案，只有代价——以及愿不愿意承认代价。')
  ];
  nodes.push(endTrue);

  // ── 第五幕后：保卫成功 → 自由探索 → 最终抉择 ──────────
  const postBattle = makeNode('post_battle', '系统', '第五幕 ｜ 黎明', '保卫神树成功',
    '最后一支敌军退去了。' +
    '\n\n' +
    '战场安静下来。天边泛起一层灰白。' +
    '\n\n' +
    '系统提示：' +
    '\n\n' +
    '「保卫神树成功。」' +
    '\n\n' +
    '你等着画面消失。等了几秒，什么都没有发生。' +
    '\n\n' +
    '系统再次提示：' +
    '\n\n' +
    '「实验尚未结束。」' +
    '\n\n' +
    '「你获得了一段自由探索的时间。」' +
    '\n\n' +
    '远处，聚落的方向升起几缕炊烟。有人还活着。'
  );
  postBattle.choices = [new Choice('去看看他们', 'free_explore', 0, 0, '', '')];
  nodes.push(postBattle);

  const freeExplore = makeNode('free_explore', '内心', '第五幕 ｜ 自由探索', '战后的世界',
    '你沿着来时的路走回去。' +
    '\n\n' +
    '粮仓的门半开着，里面已经空了。门口支着一口锅，有人熬着很稀的粥。' +
    '\n\n' +
    '矿洞的方向，裂缝被封死了，缝边长出几株野草。' +
    '\n\n' +
    '神树还立在山谷中央。树皮上的光比昨夜黯淡，却仍然亮着。' +
    '\n\n' +
    '你走到树下。一个孩子蹲在树根旁，把一块木牌轻轻靠上去。' +
    '\n\n' +
    '你站了很久。'
  );
  freeExplore.choices = [new Choice('走向神树，做最后的决定', 'final_choice', 0, 0, '', '')];
  nodes.push(freeExplore);

  const finalChoice = makeNode('final_choice', '系统', '第五幕 ｜ 最终抉择', '最初的问题',
    '系统的声音再次响起。' +
    '\n\n' +
    '「实验对象，请重新回答最初的问题。」' +
    '\n\n' +
    '「人类值得被拯救吗？」' +
    '\n\n' +
    '你看着眼前的神树，又看向山谷里那些活着的人。' +
    '\n\n' +
    '这一次，你不再是在白房间里回答一个假设。' +
    '\n\n' +
    '你必须为自己的答案负责。'
  );
  finalChoice.choices = [
    new Choice('砍倒神树。「让人类不再依赖它，真正独立地活下去。」', 'end_cut_tree',
      0, 0, 'cut_tree', '最终抉择：砍倒神树，把未来还给人类', 0, 0, false, '承担'),
    new Choice('继续守护神树。「哪怕要向人类挥刀，也要让它活着。」', 'end_guard_tree',
      0, 0, 'guard_tree', '最终抉择：继续守护神树', 0, 0, false, '压抑')
  ];
  nodes.push(finalChoice);

  const endCutTree = makeNode('end_cut_tree', '系统', '结局 ｜ 人类的黎明', '把未来还给他们',
    '你举起斧子。' +
    '\n\n' +
    '斧刃落下去的时候，整座山谷都在震动。神树的光一点点暗下去，像一盏熬干的灯。' +
    '\n\n' +
    '它倒下时，没有发出声音。' +
    '\n\n' +
    '人们从废墟里走出来。有人抬头看天，有人低头看土。从此，他们不再有神树可以依靠。' +
    '\n\n' +
    '他们要靠自己活下去。' +
    '\n\n' +
    '那只木头小鸟还放在你的口袋里。翅膀终于削完了。'
  );
  endCutTree.endingKind = 'cut';
  endCutTree.flagTexts = [
    makeFlagText('yuan_belief',
      '你想起白房间里那句「值得」。现在，你用这一斧兑现了它。'),
    makeFlagText('yuan_doubt',
      '你曾经说不值得救赎。可最后，你还是把未来还给了他们。')
  ];
  nodes.push(endCutTree);

  const endGuardTree = makeNode('end_guard_tree', '系统', '结局 ｜ 树神的守望', '向人类挥刀',
    '你转过身，面向那些想要砍树的人。' +
    '\n\n' +
    '你没有让开。树根在你身后起伏，像在呼吸。' +
    '\n\n' +
    '那天之后，你守着神树，守了很多年。山谷里的人换了一茬又一茬，只有树和你不老。' +
    '\n\n' +
    '你知道自己选了什么。' +
    '\n\n' +
    '那只木头小鸟始终放在树下，翅膀终于削完了。'
  );
  endGuardTree.endingKind = 'guard';
  endGuardTree.flagTexts = [
    makeFlagText('yuan_doubt',
      '你从一开始就问，代价由谁来付。现在你知道了，代价是那些与你为敌的人。'),
    makeFlagText('yuan_belief',
      '你说过人类值得被拯救。可当你必须选边，你选了树。')
  ];
  nodes.push(endGuardTree);

  // ── 场景图 / 结局图配置（无素材的节点保持 undefined，回退纯文字）──
  worldIntro.media = mediaFor('prologue');
  crisis1.media = mediaFor('famine');
  c1People.media = mediaFor('famine');
  c1Resource.media = mediaFor('famine');
  crisis2Grab.media = mediaFor('famine');
  c2Share.media = mediaFor('famine');
  c2Defend.media = mediaFor('famine');
  crisis2Escape.media = mediaFor('famine');
  c2Letgo.media = mediaFor('famine');
  c2Hunt.media = mediaFor('famine');
  interlude.media = mediaFor('famine');
  crisis3.media = mediaFor('mine');
  c3Ground.media = mediaFor('mine');
  c3Underground.media = mediaFor('underground');
  lastNight.media = mediaFor('tree');
  finale.media = mediaFor('battle');
  defenseA.media = mediaFor('battle');
  defenseMid.media = mediaFor('battle');
  defenseLate.media = mediaFor('battle');
  exploreRoot.media = mediaFor('underground');
  treeFall.media = mediaFor('battle');
  endWipe.media = mediaFor('ending_wipe');
  endTrue.media = mediaFor('ending_true');
  endRedeem.media = mediaFor('ending_redeem');
  endAlienation.media = mediaFor('ending_alienation');
  postBattle.media = mediaFor('battle');
  freeExplore.media = mediaFor('tree');
  finalChoice.media = mediaFor('tree');

  return nodes;
}

export const STORY: StoryNode[] = buildStory();

export function findNode(id: string): StoryNode | undefined {
  for (let i = 0; i < STORY.length; i++) {
    if (STORY[i].id === id) {
      return STORY[i];
    }
  }
  return undefined;
}

/** 取节点；找不到时返回一个安全空节点，避免页面崩溃 */
export function requireNode(id: string): StoryNode {
  const node = findNode(id);
  if (node !== undefined) {
    return node;
  }
  return makeNode('unknown', '系统', '', '', '数据缺失。');
}

export function endingName(kind: string): string {
  if (kind === 'alienation') {
    return '守护者的异化';
  }
  if (kind === 'wipe') {
    return '文明断代';
  }
  if (kind === 'redeem') {
    return '人类值得被救赎';
  }
  if (kind === 'true') {
    return '最后的守护者';
  }
  if (kind === 'cut') {
    return '人类的黎明';
  }
  if (kind === 'guard') {
    return '树神的守望';
  }
  return '';
}
