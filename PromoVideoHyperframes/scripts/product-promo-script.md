# OmniSift 产品宣传视频脚本

## 版本定位

- 形式：45 秒竖屏宣传片，适合官网首屏、自媒体投放、App Store 素材延展。
- 画面结构：左侧真实产品演示，右侧产品特点说明；底部用章节条显示当前功能段。
- 音频策略：本版先移除配音和背景音乐，靠字幕、分段剪辑和焦点动效完成表达。
- 核心口径：OmniSift / 知漏是 iOS 跨 App AI 知识捕获工具，不是空白页笔记工具。
- 主线：跨 App 捕获 -> AI 结构化卡片 -> 知识星图 -> 知识罗盘 -> 知识库回看 -> 主题整理 -> 隐私边界。

## 官网宣传主张

### 中文

捕获分散灵感，点亮你的知识星图。

知漏把来自 ChatGPT、Claude、Safari、微信、小红书、X、备忘录和截图里的片段整理成结构化知识卡片。卡片保存在设备本地，知识星图显示主题、实体与关系，知识罗盘提示下一步探索方向。

### English

Capture scattered ideas. Light your knowledge star map.

OmniSift turns useful fragments from AI chats, web pages, links, notes, and screenshots into structured knowledge cards. Cards are stored locally, the star map makes topics visible, and the compass points to what to explore next.

## 分段剪辑脚本

| 时间 | 功能段 | 左侧演示视频 | 右侧产品特点 | 焦点动效 |
| --- | --- | --- | --- | --- |
| 0.0-3.0s | 品牌开场 | App 图标和品牌名 | 捕获 -> 结构化 -> 探索 | 文字和图标淡入 |
| 2.8-8.8s | 跨 App 捕获 | 知识库/卡片详情片段 | 先保存有用片段；AI 生成标题、摘要、高亮、标签 | 卡片区域放大，高亮结构化内容 |
| 8.8-14.8s | 知识星图 | Knowledge Galaxy / 知识星图片段 | 卡片点亮个人星图；主题、实体、关系可视化 | 星图区域慢速放大，高亮星座 |
| 14.8-21.0s | 知识罗盘 | Compass / 罗盘片段 | 看见下一步路线；Lit、Pattern、Route 指引 | 罗盘中心放大，点击点提示关注 |
| 21.0-27.2s | 知识库回看 | Library / 卡片详情片段 | 按主题、来源和搜索找回；摘要、来源、相关洞察在一起 | 卡片列表和详情区域高亮 |
| 27.2-33.5s | 主题整理 | Topic Organization / 主题整理片段 | 知识库增长后，AI 辅助合并、重命名、校正主题 | 主题卡片区域放大 |
| 33.5-39.5s | 隐私边界 | Settings / 设置片段 | 无需账号、无分析追踪；卡片本地保存，显式分享文本才送云端 AI 处理 | 设置处理状态区域高亮 |
| 39.5-45.0s | 品牌收口 | App 图标和 CTA | Capture ideas. Light your map. | CTA 和隐私证明条淡入 |

## 中文右侧文案

1. 跨 App 捕获：先保存有用片段
   从 ChatGPT、Claude、Safari、微信、小红书、X、备忘录或截图里，把值得回看的部分收进知漏。

2. 知识星图：卡片点亮个人星图
   每张卡片都会沉淀为主题、实体和关系，让零散内容长成可以浏览的知识星图。

3. 知识罗盘：看见下一步路线
   罗盘读取已亮区域、重复模式、暗区和下一条探索路线，让整理后的知识可以继续行动。

4. 知识库回看：按主题、来源和搜索找回
   摘要、原文、来源、标签、实体和相关洞察保存在同一张卡片里，稍后可以快速回看。

5. 主题整理：让增长后的地图保持清晰
   知识库变大以后，AI 可以辅助合并、重命名和校正主题，让星图继续可导航。

6. 隐私边界：本地保存，清楚处理
   无需账号、无分析追踪。卡片保存在设备本地，显式分享的文本才会送云端 AI 处理。

## English Side Copy

1. Capture-first: Save the useful part first
   Capture fragments from AI chats, web pages, links, notes, and screenshots before they disappear.

2. Knowledge Galaxy: Every card lights the map
   Saved cards become topics, entities, and relations, turning scattered saves into a visible personal star map.

3. Knowledge Compass: See the next route
   The compass reads lit areas, repeating patterns, dark zones, and concrete next routes.

4. Library: Return by topic, source, and search
   Summary, source context, tags, entities, original text, and related insights stay together in one card.

5. Topic Organization: Keep the map clear as it grows
   As the library grows, AI helps merge, rename, and correct generated topics.

6. Privacy boundary: Local storage, clear processing
   No account is required. No analytics tracking. Cards are stored locally; explicitly shared text goes to cloud AI for processing.

## 生成方式

```bash
cd /Users/huangweijun/app_project/OmniSift/PromoVideoHyperframes
npm run check
npm run render:zh
npm run render:en
```

## 后续可选迭代

- 如果仍需要配音，建议重新生成一版更自然的中文/英文 TTS，再以低音量旁白叠加；当前版本已按无配音自媒体版设计。
- 如果官网需要横版，可以沿用分段结构，改为左 60% 演示、右 40% 文案的 16:9 版本。
