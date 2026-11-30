/**
 * 单主角心理剖面：行动、理性面、共情面。
 * 状态只影响叙事呈现，不直接改数值。
 */
import { isEmpathyCrisis } from './GameEngine';

/** 行动面：观察 / 怀疑 / 看穿 */
export function playerStatus(doubt: boolean, planDig: boolean): string {
  if (planDig) {
    return '看穿';
  }
  if (doubt) {
    return '怀疑';
  }
  return '观察';
}

/** 理性面：坚定 / 动摇 / 迷惘 */
export function reasonStatus(resource: number, population: number, finalPhase: boolean): string {
  if (finalPhase) {
    return '迷惘';
  }
  if (resource <= 40 || population <= 40) {
    return '动摇';
  }
  return '坚定';
}

/** 共情面：共情 / 动摇 / 崩溃 */
export function empathyStatus(population: number, humanity: number, selfTrust: number): string {
  if (isEmpathyCrisis(population, humanity, selfTrust)) {
    return '崩溃';
  }
  if (population <= 40 || humanity <= 50 || selfTrust <= 45) {
    return '动摇';
  }
  return '共情';
}

/** 是否已进入终局或结局阶段 */
export function isFinalPhase(nodeId: string): boolean {
  return nodeId === 'tree_fall' || nodeId.indexOf('end_') === 0;
}
