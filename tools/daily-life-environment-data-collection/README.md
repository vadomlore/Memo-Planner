# 工况日记自动记录工具

这个项目会在本机定时采集以下信息，并写入 `data/daily_log.json`：

- 当前天气
- 当前温度
- 当前湿度
- 当前空气质量
- 根据星期自动判断的工作地点
- 当日热点事件 1 到 N 条

默认规则：

- 周一、周三、周五：武侯区 国际花园
- 周二、周四：成都西芯大道7号 西门子创新中心
- 周六、周日：默认沿用武侯区 国际花园，可在配置里修改

数据源：

- 天气和空气质量：Open-Meteo 公开 API，无需 key
- 热点事件：百度热榜 API，失败时回退到今日头条热榜 API，均无需 key

## 快速开始

### 1. 创建虚拟环境

```powershell
cd .\tools\daily-life-environment-data-collection
py -3 -m venv .venv
```

### 2. 安装依赖

```powershell
.\.venv\Scripts\python.exe -m pip install --upgrade pip
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
```

### 3. 手动测试一次

```powershell
scripts\run_agent.bat --slot morning
```

执行成功后会生成：

- `data/daily_log.json`

### 4. 注册 Windows 定时任务

请用管理员身份打开 PowerShell，然后运行：

```powershell
Set-ExecutionPolicy -Scope Process Bypass
.\scripts\register_tasks.ps1
```

注册后会有 4 个任务：

- `DailyWorkJournal-Startup`
- `DailyWorkJournal-Morning`
- `DailyWorkJournal-Noon`
- `DailyWorkJournal-Evening`
- `DailyWorkJournal-Night`

## JSON 输出样例

```json
[
  {
    "Date": "2026-04-03 09:30:00",
    "LogDate": "2026-04-03",
    "dayOfWeek": "星期五",
    "timeSlot": "morning",
    "Location": "武侯区 国际花园",
    "District": "武侯区",
    "Weather": "小雨",
    "Temperature": 19.6,
    "humidity": 83,
    "airQuality": 41,
    "pm2_5": 8.1,
    "pm10": 16.4,
    "HotEvents": [
      "示例事件 1",
      "示例事件 2"
    ],
    "HotEventsSource": "Baidu Realtime",
    "triggerReason": "scheduled"
  }
]
```

## 可改配置

配置文件在：`config/journal_config.json`

可以修改：

- 输出文件路径
- 时间点
- 每星期每天对应的地点
- 热点条数
- 经纬度

## 调度逻辑

- 9:30 写一次 `morning`
- 12:00 写一次 `noon`
- 17:00 写一次 `evening`
- 21:00 写一次 `night`
- Windows 启动时运行一次 `--startup`

启动补跑逻辑：

- 09:00 之后且未到 12:00：补 `morning`
- 12:00 之后且未到 17:00：补 `noon`
- 17:00 之后：补 `evening`

`night` 只在 21:00 当时执行。如果晚上没有开机，不会在第二天启动时补写。

同一天同一个 `timeSlot` 不会重复写入。

如果任务注册时报权限错误，通常就是 PowerShell 不是管理员身份。

## 在 Memo Planner 里的作用

这份数据会提供给每日整理、复盘和周总结使用，帮助 AI 结合当天环境信号判断：

- 当前工作地点
- 天气和空气质量是否适合高强度输出
- 是否出现环境变化导致的状态波动
- 当天热点信息是否需要纳入上下文