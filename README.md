# gemini4-trio（v2 单主控精简版）

> **v2 演进说明（2026-12）**：本仓库 v1 原采用「Neon + Carbon + Hydrogen/Argon」三模型 `swarm` 协同与逢改必跑 `g4-review`。但在共享 Antigravity 同一配额池下实测发现，频繁拉起同家族多模型会产生 **2.5×~5× 冷启动重复税**与同源伪异构损耗。因此 **v2 全面重构为「单主控极简闭环（方案 B）」**：日常直干省掉 **75%~85% 额度消耗**，同时保留轻量只读子代理护上下文与高危变更 `--deep` 物理只读终审。

一套面向 **Antigravity** 的实战全局规则与硬守门工具集：`GEMINI.md` 单主控极简协同规则 + `research` 轻量只读分流 + 主会话 `/deep-think red-team` 零开销内省 + 仅高危生产变更触发 `g4-review --deep` 物理只读硬拦截。

---

## 一句话丢给 Antigravity 自动安装

把下面这段话直接复制发送给你的 Antigravity（无需手动建目录或配置权限，若你本机已有自定义 `GEMINI.md` 也会先备份再安全合并）：

```text
请从 GitHub 组织 lhg-x 下的公开仓库 gemini4-trio 拉取最新版，帮我把仓库里的单主控全局规则 GEMINI.md 装到 ~/.gemini/GEMINI.md（如果我本地已经有 GEMINI.md，请先备份再把新规则合并进去，别覆盖我原有的配置），再把 g4-review 安装到 ~/.local/bin/g4-review 并赋予可执行权限，并把可选按需技能 skills/ux-motion-polish 同步到 ~/.gemini/config/skills/ux-motion-polish（推荐同时安装 lhg-x/deep-think 到 ~/.gemini/config/skills/deep-think 以配合第 5/7/9 条使用），最后跑一遍 g4-review --help 确认可用。
```

---

## 架构一览（v2 单主控精简闭环）

| 角色位 | 实现方式 | 职责与边界 | 为什么这样改 |
| :--- | :--- | :--- | :--- |
| **1. 单主控闭环（默认唯一执行者）** | `Gemini 4 Neon` | 唯一对话入口、方案设计、前后端与脚本编码、常规测试与实跑验证 | 共享配额池下消除 2.5×~5× 冷启动重复税，常规任务零协调损耗 |
| **2. 方案挑刺内省（零冷启动）** | 主会话 `/deep-think red-team` | 架构设计、数据模型、重大重构前自查盲区、架构六纪律与二三阶影响 | 不另起同源 `swarm`，零冷启动额度开销（极高风险时可手动单次请跨厂商模型复核） |
| **3. 轻量只读分流（防上下文爆表）** | `research` 子代理 | 仅在跨目录检索、连读 5+ 大文件或排查长日志时委托只读查找 | 只向主会话返回精简结论，护住主会话上下文水位 |
| **4. 高危物理只读终审** | `g4-review --deep` | **仅限资金、权限/鉴权、对外发消息/公开发布、写生产或不可逆持久数据改动** | 日常改动靠确定性测试/构建闭环（零 Token）；高危才付一次终审成本 |

### 物理只读硬拦截机制：`g4-review`

通过 `--settings` 在 Antigravity 底层权限引擎中物理 `deny` 掉 `write_file(*)`、`command(*)`、`mcp(*)`（仅留 `read_file(*)`），哪怕全局开着 Turbo 放行模式，高危终审员依然零写入；且强制每条 `BLOCK` 给出可复现 `trigger`。

![g4-review 自审名场面](assets/fig2-self-review-block-to-pass.png)

<details>
<summary>历史归档：查看 v1 三角协同架构图（已于 v2 降本重构）</summary>

v1 通过 `swarm` 常驻协调 Neon / Carbon / Hydrogen / Argon 四角色并逢改必跑 `g4-review`；实测在同源共享配额池下上下文与额度膨胀明显，v2 已默认停用常规 `swarm`（仅在显式输入 `/swarm` 或 `/teamwork` 时启用）。

![v1 Gemini 4 元素三角协同架构](assets/fig1-trio-architecture.png)

</details>

---

## 手动安装（不想让 Agent 装也可以直接跑脚本）

### 前置条件

1. 已安装并登录 Antigravity CLI（`agy`），确认可调用 `agy models`。
2. 本机具备 `python3`（3.8+）与 `git`（可选推荐搭配安装 [lhg-x/deep-think](https://github.com/lhg-x/deep-think)）。

### 运行安装脚本

```bash
git clone https://github.com/lhg-x/gemini4-trio.git
cd gemini4-trio
chmod +x install.sh
./install.sh
```

安装脚本安全策略：
- 默认（安全模式）：若 `~/.gemini/GEMINI.md` 已存在且内容不同，会先自动生成带时间戳备份 `~/.gemini/GEMINI.md.bak.<时间戳>`，并保存参考副本 `~/.gemini/GEMINI.md.gemini4-trio`，绝不直接覆盖你的原有全局规则；
- `./install.sh --append`：备份后安全追加新规则（若检测到旧版 v1 三模型规则，会保存 v2 参考副本并提示对比合并或使用 `--force` 升级，避免新旧规则冲突）；
- `./install.sh --force`：备份后直接覆盖 `~/.gemini/GEMINI.md`。

---

## `g4-review` 常用命令（仅高危改动按需调用）

日常功能、脚本、样式与常规修 Bug **不跑 `g4-review`**，靠类型检查、构建、单元测试和真实运行实测闭环即可；涉及**资金计算、权限/登录鉴权、对外发消息/公开发布、写生产或不可逆持久数据**时再执行：

```bash
# 1. 高危改动深度审查（默认启用 gemini-4-argon-high），并把真实测试输出喂给终审员
g4-review --deep --test "pytest tests/auth/" --context "新增订单退款与权限校验"

# 2. 仅审查已暂存高危改动
g4-review --deep --staged --test "npm test"

# 3. 审查整个特性分支相对 main 的净改动
g4-review --deep --base main --test "npm test" --context "重构支付回调"

# 4. 非 Git 目录或指定高危文件专项审查
g4-review --deep --files path/to/billing.py --test "python3 -m py_compile path/to/billing.py"

# 5. BLOCK（退出码 2）修复后，按终端提示带同一会话复审（最多 2 轮）
g4-review --deep --resume <conversation_id> --test "npm test"

# 6. 输出结构化 JSON（便于接 CI 或自动化脚本）
g4-review --deep --staged --json
```

### 退出码说明

- `0`：`PASS`（或当前范围无变更）
- `2`：`BLOCK`（发现可复现阻断级缺陷，或 `--test` 验证命令失败）
- `1`：参数错误、Git 仓库异常、`--resume` 空变更或 `agy` 执行失败（fail-closed，绝不误放行）

---

## 额度与上下文防爆表设计

1. **停用常规多模型冷启动税**：常规工作一律单主控直接完成，省去 2.5×~5× 重复灌注系统提示词与源码的消耗。
2. **重度只读委派 `research`**：跨目录搜索、连读 5+ 大文件或长日志排查交由轻量 `research` 子代理，只向主会话返回精简结论。
3. **长对话主动收口**：历经多轮大型任务后主动提示执行 `/compact` 或新开窗口（不中途强切长对话模型）。
4. **Antigravity 额度说明**：基础额度与消费端 Gemini Web / App 相互独立；仅开启超额付费 AI Credits 时才扣共用积分池。

---

## 按需扩展：`ux-motion-polish`（前期设计 / 收尾 UX 与动效打磨）

仓库内置一套可选按需 Skill（[skills/ux-motion-polish/SKILL.md](skills/ux-motion-polish/SKILL.md)，`install.sh` 会自动安装到 `~/.gemini/config/skills/ux-motion-polish/`）：

- **平时零消耗**：日常写功能、做后端或修 Bug 时**不会加载**，不占常规会话上下文与额度。
- **按需激活**：仅在**项目前期交互设计**或**项目收尾 UX/动效打磨**（或 `/ux-motion-polish`）时加载执行：
  1. **用户体验 8 条减法审查**（“复杂留给系统，不要留给用户”）；
  2. **按 12 类「状态变化」排查动效 + 7 条硬标准**（统一曲线节奏、可打断跟手、合成层高帧率、尊重 `prefers-reduced-motion`、覆盖手机/窄窗/宽屏/深浅色）；
  3. **主会话 `/deep-think red-team` 自查 + 真机/浏览器亲手走查实测验收**（不拉 `Carbon`，普通 UX 优化不跑 `g4-review`，仅触及高危生产数据时才跑 `g4-review --deep`）。

## License

[MIT](LICENSE)
