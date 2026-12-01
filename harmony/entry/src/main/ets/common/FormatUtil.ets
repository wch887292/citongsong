/**
 * 通用格式化工具。
 */
export function formatMs(ms: number): string {
  const total = Math.max(0, Math.floor(ms / 1000));
  const m = Math.floor(total / 60);
  const s = total % 60;
  const ss = s < 10 ? '0' + String(s) : String(s);
  return String(m) + ':' + ss;
}