import { describe, it, expect } from '@ohos/hypium';
import {
  clampStat, applyChoice, resolveEndingId, restoreState, isEmpathyCrisis,
  hasFlag, relStatus, sacrificeCount
} from '../main/ets/model/GameEngine';
import { Choice, GameState } from '../main/ets/model/GameTypes';

/**
 * GameEngine 纯逻辑单元测试（Mock 打桩）：
 * 覆盖正常、边界、异常三类用例，不依赖设备 UI，可脱离界面独立核验。
 */
export default function gameEngineTest() {
  describe('GameEngineTest', () => {
    // ===================== 正常类 =====================
    it('clampStat_正常_范围内返回原值', 0, () => {
      expect(clampStat(50)).assertEqual(50);
    });

    it('clampStat_正常_小数四舍五入', 0, () => {
      expect(clampStat(3.6)).assertEqual(4);
      expect(clampStat(3.4)).assertEqual(3);
    });

    it('applyChoice_正常_资源人口结算与保人计数', 0, () => {
      const s = new GameState();
      const c = new Choice('开仓放粮', 'c1_people', -20, -10, 'open', '', 0, 0, true, '共情');
      const next = applyChoice(s, c, '半仓粮');
      expect(next.resource).assertEqual(80);
      expect(next.population).assertEqual(90);
      expect(next.protectCount).assertEqual(1);
      expect(hasFlag(next, 'open')).assertTrue();
      expect(next.history.length).assertEqual(1);
    });

    it('applyChoice_正常_消耗资源保人让人性回升', 0, () => {
      const s = new GameState();
      s.humanity = 80;
      const c = new Choice('', 'x', -5, 0, '', '', 0, 0, false, '承担');
      const next = applyChoice(s, c, 't');
      expect(next.humanity).assertEqual(84);
    });

    it('applyChoice_正常_牺牲人口让人性下滑', 0, () => {
      const s = new GameState();
      s.humanity = 80;
      const c = new Choice('', 'x', 0, -10, '', '', 0, 0, false, '压抑');
      const next = applyChoice(s, c, 't');
      expect(next.humanity).assertEqual(75);
      expect(sacrificeCount(next)).assertEqual(1);
    });

    it('resolveEndingId_正常_默认进入最后的守护者', 0, () => {
      const s = new GameState();
      expect(resolveEndingId(s)).assertEqual('end_true');
    });

    it('restoreState_正常_合法存档可恢复', 0, () => {
      const raw = '{"schemaVersion":3,"nodeId":"prologue_1","resource":80,"population":90,' +
        '"humanity":75,"rootStability":100,"selfTrust":100,"protectCount":1,' +
        '"relCarpenter":60,"relGirl":55,"relSoldier":50,"stance":"belief","flags":["open"],"history":[]}';
      const state = restoreState(raw);
      expect(state !== null).assertTrue();
      if (state !== null) {
        expect(state.resource).assertEqual(80);
        expect(state.population).assertEqual(90);
        expect(state.humanity).assertEqual(75);
        expect(state.stance).assertEqual('belief');
      }
    });

    // ===================== 边界类 =====================
    it('clampStat_边界_下限截断为0', 0, () => {
      expect(clampStat(0)).assertEqual(0);
      expect(clampStat(-1)).assertEqual(0);
      expect(clampStat(-100)).assertEqual(0);
    });

    it('clampStat_边界_上限截断为100', 0, () => {
      expect(clampStat(100)).assertEqual(100);
      expect(clampStat(101)).assertEqual(100);
      expect(clampStat(999)).assertEqual(100);
    });

    it('isEmpathyCrisis_边界_人口恰好20触发', 0, () => {
      expect(isEmpathyCrisis(20, 50, 50)).assertTrue();
      expect(isEmpathyCrisis(21, 50, 50)).assertFalse();
    });

    it('isEmpathyCrisis_边界_人性恰好25不触发', 0, () => {
      expect(isEmpathyCrisis(50, 25, 50)).assertFalse();
      expect(isEmpathyCrisis(50, 24, 50)).assertTrue();
    });

    it('resolveEndingId_边界_根基20触发文明断代', 0, () => {
      const s = new GameState();
      s.resource = 20;
      expect(resolveEndingId(s)).assertEqual('end_wipe');
    });

    it('resolveEndingId_边界_根基21不触发断代', 0, () => {
      const s = new GameState();
      s.resource = 21;
      expect(resolveEndingId(s)).assertEqual('end_true');
    });

    it('relStatus_边界_各阈值分段', 0, () => {
      expect(relStatus(20)).assertEqual('敌对');
      expect(relStatus(21)).assertEqual('疏远');
      expect(relStatus(60)).assertEqual('普通');
      expect(relStatus(80)).assertEqual('信任');
      expect(relStatus(81)).assertEqual('深度信任');
    });

    // ===================== 异常类 =====================
    it('clampStat_异常_NaN归零', 0, () => {
      expect(clampStat(NaN)).assertEqual(0);
    });

    it('clampStat_异常_无穷归零', 0, () => {
      expect(clampStat(Infinity)).assertEqual(0);
      expect(clampStat(-Infinity)).assertEqual(0);
    });

    it('restoreState_异常_非法JSON返回null', 0, () => {
      expect(restoreState('not a json') === null).assertTrue();
      expect(restoreState('') === null).assertTrue();
    });

    it('restoreState_异常_缺少nodeId返回null', 0, () => {
      expect(restoreState('{}') === null).assertTrue();
      expect(restoreState('{"resource":50}') === null).assertTrue();
    });

    it('restoreState_异常_nodeId指向不存在节点返回null', 0, () => {
      expect(restoreState('{"nodeId":"ghost_node"}') === null).assertTrue();
    });
  });
}
