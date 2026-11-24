# gemini4-trio

用 **纯 Gemini 4 元素家族**（`Neon` / `Carbon` / `Hydrogen` / `Argon`）在 **Antigravity** 中实现“总指挥 + 反方军师 + 隔离重活执行 + 物理只读代码终审”的闭环工作流。

不用凑齐 Claude / GPT / Gemini 三家顶配，一套全局 `GEMINI.md` 规则 + 原生 `swarm` 编排 + 物理只读硬守门脚本 `g4-review`，就能在单家模型内跑通上下文隔离与强角色对抗。

---

## 一句话丢给 Antigravity 自动安装

把下面这段话直接复制发送给你的 Antigravity（无需你手动建目录或配置权限，若你本机已有自定义 `GEMINI.md` 也会先备份再安全合并）：

```text
请从 GitHub 组织 lhg-x 下的公开仓库 gemini4-trio 拉取最新版，帮我把仓库里的全局规则 GEMINI.md 装到 ~/.gemini/GEMINI.md（如果我本地已经有 GEMINI.md，请先备份再把新规则合并进去，别覆盖我原有的配置），再把 g4-review 安装到 ~/.local/bin/g4-review 并赋予可执行权限，并把可选按需技能 skills/ux-motion-polish 同步到 ~/.gemini/config/skills/ux-motion-polish，最后跑一遍 g4-review --help 和临时仓库冒烟测试确认可用。
```

---

## 架构一览

![Gemini 4 元素三角协同架构](assets/fig1-trio-architecture.png)

| 角色位 | 指定模型 | 职责与边界 | 为什么这样分 |
| :--- | :--- | :--- | :--- |
| **1 号位：总指挥 + 前端/文案** | `Gemini 4 Neon` | 唯一对话入口、拆解需求、前端视觉与人话文案、`<50` 行小改、汇总验收 | 可沟通性最强，自带人话文案能力，砍掉多余文案润色调用 |
| **2 号位：反方军师 + 终审守门** | `Gemini 4 Carbon (High)` | 大方案**反方挑刺**（不看 Neon 草稿）；交付前 `g4-review` **物理只读终审** | 强行站反方打破同源自我哄骗，联合真实测试输出抓漏审 |
| **3 号位：隔离重活执行官** | `Hydrogen (XHigh)` / `Argon (High)` | 仅接接口定死的独立后端/脚本（`Hydrogen`）或大代码库/安全重构（`Argon`） | 原生 `swarm(workspace:"share")` 工作树隔离，干完交回验收即销毁 |

### 真实自审效果：`g4-review` 审自己

通过 `--settings` 在 Antigravity 底层权限引擎中物理 `deny` 掉 `write_file(*)`、`command(*)`、`mcp(*)`（仅留 `read_file(*)`），哪怕全局开着 Turbo 放行模式，终审员依然零写入。

![g4-review 自审名场面](assets/fig2-self-review-block-to-pass.png)

---

## 手动安装（不想让 Agent 装也可以直接跑脚本）

### 前置条件

1. 已安装并登录 Antigravity CLI（`agy`），确认可调用 `agy models`。
2. Antigravity 已启用原生 `swarm` 插件，本机具备 `python3`（3.8+）与 `git`。

### 运行安装脚本

```bash
git clone https://github.com/lhg-x/gemini4-trio.git
cd gemini4-trio
chmod +x install.sh
./install.sh
```

安装脚本安全策略：
- 默认（安全模式）：若 `~/.gemini/GEMINI.md` 已存在且内容不同，会先自动生成带时间戳备份 `~/.gemini/GEMINI.md.bak.<时间戳>`，并保存参考副本 `~/.gemini/GEMINI.md.gemini4-trio`，绝不直接覆盖你的原有全局规则；
- `./install.sh --append`：备份后将本仓库规则追加到现有 `GEMINI.md` 末尾；
- `./install.sh --force`：备份后直接覆盖 `~/.gemini/GEMINI.md`。

---

## `g4-review` 常用命令

```bash
# 1. 默认审查当前 Git 仓库全部未提交改动，并把真实测试输出喂给终审员
g4-review --test "npm test"

# 2. 仅审查已暂存改动（适合挂进 pre-commit）
g4-review --staged --test "pytest"

# 3. 审查整个特性分支相对 main 的净改动，并附上原始需求上下文
g4-review --base main --test "npm test" --context "新增订单退款接口"

# 4. 涉及资金、权限、登录、外发消息或持久数据时，开启 Argon 深度安全审查
g4-review --deep --test "pytest tests/auth/"

# 5. 非 Git 目录或指定文件专项审查
g4-review --files path/to/script.py --test "python3 -m py_compile path/to/script.py"

# 6. BLOCK（退出码 2）修复后，按终端提示带同一会话复审（最多 2 轮）
g4-review --resume <conversation_id> --test "npm test"

# 7. 输出结构化 JSON（便于接 CI 或自动化脚本）
g4-review --staged --json
```

### 可选：挂载 Git `pre-commit` 硬拦截

```bash
cat <<'EOF' > .git/hooks/pre-commit
#!/usr/bin/env bash
set -e
g4-review --staged
EOF
chmod +x .git/hooks/pre-commit
```

### 退出码说明

- `0`：`PASS`（或当前范围无变更）
- `2`：`BLOCK`（发现可复现阻断级缺陷，或 `--test` 验证命令失败）
- `1`：参数错误、Git 仓库异常、`--resume` 空变更或 `agy` 执行失败（fail-closed，绝不误放行）

---

## 额度消耗说明

- 本方案中的所有 Gemini 4 元素（`Neon` / `Carbon` / `Hydrogen` / `Argon`）共享同一个 **Antigravity 基础额度池**，因此 [GEMINI.md](GEMINI.md) 中内置了“克制派活”原则：50 行以内小改与前端联调由主控直接做完，不拉 `swarm`。
- Antigravity 基础额度与消费端 Gemini Web / App 相互独立；仅当开启超额使用付费 AI Credits 时才会扣共用积分池。

---

## 按需扩展：`ux-motion-polish`（前期设计 / 收尾 UX 与动效打磨）

仓库同时内置了一套可选按需 Skill（[skills/ux-motion-polish/SKILL.md](skills/ux-motion-polish/SKILL.md)，`install.sh` 会自动安装到 `~/.gemini/config/skills/ux-motion-polish/`）：

- **平时零消耗**：日常写功能、做后端或修 Bug 时**不会加载**，不占常规会话上下文与额度。
- **按需激活**：当你在**项目前期交互设计**或**项目收尾优化**时提到用户体验、交互减法、苹果级产品动效（或 `/ux-motion-polish`），主控 `Neon` 会自动加载该 Skill 执行闭环：
  1. **用户体验 8 条减法审查**（“复杂留给系统，不要留给用户”）；
  2. **按 12 类「状态变化」排查动效 + 7 条硬标准**（统一曲线节奏、可打断跟手、合成层高帧率、尊重 `prefers-reduced-motion`、覆盖手机/窄窗/宽屏/深浅色）；
  3. **大范围打磨按需拉 `Carbon` 反方盲审 + `Neon` 浏览器亲手走查 + `g4-review` 物理只读终审**（仅验证就绪并汇报，不擅自推送或上线）。

## License

[MIT](LICENSE)
