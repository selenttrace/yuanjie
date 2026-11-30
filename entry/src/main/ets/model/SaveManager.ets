import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { GameState } from './GameTypes';
import { restoreState } from './GameEngine';

const STORE_NAME: string = 'yuanmu_experiment';
const SAVE_KEY: string = 'game_state_v1';
/** 跨周目结局图鉴：独立 key，重开新局不会被清掉 */
const ENDINGS_KEY: string = 'unlocked_endings_v1';

/**
 * 基于 Preferences 的本地存档：
 * 只保存节点、资源、人口、隐藏标记与决策历史，退出后重进可继续。
 */
export class SaveManager {
  private store: preferences.Preferences | undefined = undefined;
  /** 顺序保存队列：所有写入按序执行，避免后发先至的竞态 */
  private saveQueue: Promise<void> = Promise.resolve();

  async init(context: common.UIAbilityContext): Promise<void> {
    try {
      this.store = await preferences.getPreferences(context, { name: STORE_NAME });
    } catch (error) {
      this.store = undefined;
    }
  }

  async save(state: GameState): Promise<boolean> {
    if (this.store === undefined) {
      return false;
    }
    // 立即生成快照，防止排队期间 state 又被修改
    const snapshot: string = JSON.stringify(state);
    let success: boolean = true;
    this.saveQueue = this.saveQueue.then(async () => {
      if (this.store === undefined) {
        success = false;
        return;
      }
      try {
        await this.store.put(SAVE_KEY, snapshot);
        await this.store.flush();
      } catch (error) {
        success = false;
      }
    });
    await this.saveQueue;
    return success;
  }

  async load(): Promise<GameState | null> {
    if (this.store === undefined) {
      return null;
    }
    try {
      const raw = await this.store.get(SAVE_KEY, '');
      if (typeof raw !== 'string' || raw.length === 0) {
        return null;
      }
      return restoreState(raw);
    } catch (error) {
      return null;
    }
  }

  async clear(): Promise<void> {
    if (this.store === undefined) {
      return;
    }
    // 等待之前的保存任务完成，避免清除后又把旧数据写回
    await this.saveQueue;
    try {
      await this.store.delete(SAVE_KEY);
      await this.store.flush();
    } catch (error) {
      // 清理失败不阻断重新开始
    }
  }

  /** 读取已解锁的结局（跨周目保留，重开不清理） */
  async loadUnlockedEndings(): Promise<string[]> {
    if (this.store === undefined) {
      return [];
    }
    try {
      const raw = await this.store.get(ENDINGS_KEY, '');
      if (typeof raw === 'string' && raw.length > 0) {
        const arr = JSON.parse(raw) as string[];
        if (Array.isArray(arr)) {
          return arr.filter(x => typeof x === 'string');
        }
      }
    } catch (error) {
      // 读取失败视为暂无记录
    }
    return [];
  }

  /** 记录一个新解锁的结局（去重） */
  async addUnlockedEnding(kind: string): Promise<void> {
    if (this.store === undefined || kind.length === 0) {
      return;
    }
    const cur = await this.loadUnlockedEndings();
    if (cur.indexOf(kind) >= 0) {
      return;
    }
    cur.push(kind);
    try {
      await this.store.put(ENDINGS_KEY, JSON.stringify(cur));
      await this.store.flush();
    } catch (error) {
      // 记录失败不影响游戏
    }
  }
}
