/**
 * 长辈模式字号缩放（P1-H4）：
 * - elderMode 开启时，接入的文字统一放大 ELDER_SCALE 倍；
 * - 组件通过 @StorageProp('elderMode') 订阅开关状态并传入 scaled()，
 *   开关切换时所有接入组件自动重渲染；
 * - 用法：.fontSize(scaled(16, this.elderMode))
 */
export const ELDER_SCALE: number = 1.25;

export function scaled(base: number, elder: boolean): number {
  return elder ? Math.round(base * ELDER_SCALE) : base;
}
