/** 时间与文本格式化工具，纯函数。 */
export class TimeUtil {
  static pad(n: number): string {
    return n < 10 ? '0' + n.toString() : n.toString();
  }

  static clock(ts: number): string {
    const d: Date = new Date(ts);
    return TimeUtil.pad(d.getHours()) + ':' + TimeUtil.pad(d.getMinutes());
  }

  static dateLabel(ts: number): string {
    const d: Date = new Date(ts);
    const weeks: string[] = ['日', '一', '二', '三', '四', '五', '六'];
    return (d.getMonth() + 1).toString() + '月' + d.getDate().toString() + '日 · 周' + weeks[d.getDay()];
  }

  static greeting(hour: number): string {
    if (hour < 6) {
      return '夜间值守';
    }
    if (hour < 11) {
      return '早上好';
    }
    if (hour < 14) {
      return '中午好';
    }
    if (hour < 18) {
      return '下午好';
    }
    return '晚上好';
  }

  static ago(ts: number, now: number): string {
    const diff: number = Math.max(0, now - ts);
    const min: number = Math.floor(diff / 60000);
    if (min < 1) {
      return '刚刚';
    }
    if (min < 60) {
      return min.toString() + ' 分钟前';
    }
    const hour: number = Math.floor(min / 60);
    if (hour < 24) {
      return hour.toString() + ' 小时前';
    }
    return Math.floor(hour / 24).toString() + ' 天前';
  }

  static duration(minutes: number): string {
    if (minutes < 60) {
      return Math.round(minutes).toString() + ' 分钟';
    }
    return (minutes / 60).toFixed(1) + ' 小时';
  }

  static one(v: number): string {
    return v.toFixed(1);
  }

  static int(v: number): string {
    return Math.round(v).toString();
  }
}
