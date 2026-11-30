/**
 * 实验日志：随着玩家做出更多抉择，逐条解锁。
 * 解锁阈值依据决策历史长度，最后一条需要走完全程。
 */
export class ExperimentLogEntry {
  code: string = '';
  title: string = '';
  content: string = '';
  threshold: number = 0;
  unlocked: boolean = false;
}

function makeLog(code: string, title: string, content: string, threshold: number, unlocked: boolean): ExperimentLogEntry {
  const entry = new ExperimentLogEntry();
  entry.code = code;
  entry.title = title;
  entry.content = content;
  entry.threshold = threshold;
  entry.unlocked = unlocked;
  return entry;
}

export function experimentLogs(historyCount: number): ExperimentLogEntry[] {
  const logs: ExperimentLogEntry[] = [];
  logs.push(makeLog('001', '自我牺牲', '观测问题：人类是否具有自我牺牲精神？\n第一轮危机给出了答案——他们愿意。',
    1, historyCount >= 1));
  logs.push(makeLog('002', '生存压力', '观测问题：生存压力是否会改变道德判断？\n答案不是“会不会”，而是“需要多少轮”。',
    3, historyCount >= 3));
  logs.push(makeLog('003', '视角转换', '观测问题：守护者何时开始把“人”读作“人口”？\n记录显示，通常发生在第三次牺牲之后。',
    5, historyCount >= 5));
  logs.push(makeLog('004', '优先级', '观测问题：文明存续是否高于个体生命？\n样本给出的答案越来越一致，也越来越轻。',
    7, historyCount >= 7));
  logs.push(makeLog('005', '被守护者的记忆', '观测问题：被牺牲者是否记得？\n幻境中的居民拥有完整记忆。他们会记得每一次献祭。',
    9, historyCount >= 9));
  logs.push(makeLog('006', '人类反戈', '观测结论：反戈不需要武器。\n只要守护者先把人当作耗材，被守护者就会先把守护者当作压迫者。',
    11, historyCount >= 11));
  logs.push(makeLog('007', '问卷背面', '最终记录：树必定倒塌，这是设定，不是失败。\n实验真正观测的，是树倒之后，守护者还剩下什么。',
    12, historyCount >= 12));
  return logs;
}
