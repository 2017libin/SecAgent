# Claude Code 越权接口扫描使用流程

这份文档描述的是模板当前的 hardened 版本：它不再只是“多 agent 协作”，而是一个带阶段门禁、artifact 校验和独立 verifier 的 staged audit harness。

## 1. 适用目标

这套流程适合审计：

- 水平越权，如通过修改资源 ID 访问他人数据
- 垂直越权，如普通用户调用管理员接口
- 租户边界绕过，如跨 tenant 或 org 访问资源
- 路由层、控制器层、服务层之间的授权缺口

## 2. 模板位置

模板目录：

`/home/lb/tmp/claude-priv-esc-template`

核心内容：

- `agents/`
  - `route-inventory.md`
  - `authz-tracer.md`
  - `idor-checker.md`
  - `finding-verifier.md`
  - `report-normalizer.md`
- `prompts/`
  - 总控 prompt
  - 各阶段执行 prompt
- `schemas/`
  - JSON artifact contract
- `scripts/`
  - artifact validator
  - report validator
  - scan manifest 管理脚本
- `run-one-shot-audit.sh`
  - staged runner

## 3. 和旧版本相比，变化在哪里

当前版本新增了 4 个关键约束：

1. 每个 JSON artifact 都要通过 schema 校验
2. 校验失败会触发一次 repair pass
3. repair 后仍失败就停止，不把坏数据传给下一阶段
4. `confirmed` 结论必须先经过 `finding-verifier`

因此它更接近 harness engineering，而不是只靠 prompt 自律的工作流。

## 4. 推荐目录

在待审计仓库中，这些路径会被使用：

```text
audit/artifacts/routes.json
audit/artifacts/authz_map.json
audit/artifacts/idor_suspects.json
audit/artifacts/verified_findings.json
audit/artifacts/scan_manifest.json
audit/reports/privilege-escalation-report.md
audit/reports/privilege-escalation-report.template.md
audit/logs/
audit/schemas/
```

## 5. 先复制到指定项目目录

这套模板默认按项目级方式使用，优先复制到目标仓库的 `.claude/agents/`。

不建议优先安装到全局 `~/.claude/agents/`，因为越权扫描通常和具体项目结构强相关，项目级目录更容易复现、版本化和隔离。

先在目标仓库里准备目录并复制模板文件：

```bash
TARGET_REPO=/path/to/your/repo

mkdir -p "$TARGET_REPO/.claude/agents"
mkdir -p "$TARGET_REPO/audit/artifacts" "$TARGET_REPO/audit/reports" "$TARGET_REPO/audit/logs" "$TARGET_REPO/audit/schemas"

cp /home/lb/tmp/claude-priv-esc-template/agents/*.md "$TARGET_REPO/.claude/agents/"
cp /home/lb/tmp/claude-priv-esc-template/schemas/*.json "$TARGET_REPO/audit/schemas/"
cp /home/lb/tmp/claude-priv-esc-template/reports/privilege-escalation-report.template.md "$TARGET_REPO/audit/reports/"
```

例如：

```bash
TARGET_REPO=/home/lb/source/myapp

mkdir -p "$TARGET_REPO/.claude/agents"
mkdir -p "$TARGET_REPO/audit/artifacts" "$TARGET_REPO/audit/reports" "$TARGET_REPO/audit/logs" "$TARGET_REPO/audit/schemas"

cp /home/lb/tmp/claude-priv-esc-template/agents/*.md "$TARGET_REPO/.claude/agents/"
cp /home/lb/tmp/claude-priv-esc-template/schemas/*.json "$TARGET_REPO/audit/schemas/"
cp /home/lb/tmp/claude-priv-esc-template/reports/privilege-escalation-report.template.md "$TARGET_REPO/audit/reports/"
```

## 6. 复制完成后，一键启动 Claude Code 扫描项目

最推荐直接使用 staged runner：

```bash
TARGET_REPO=/path/to/your/repo
bash /home/lb/tmp/claude-priv-esc-template/run-one-shot-audit.sh "$TARGET_REPO"
```

如果你已经在项目根目录下，也可以直接这样：

```bash
cd /path/to/your/repo
bash /home/lb/tmp/claude-priv-esc-template/run-one-shot-audit.sh "$(pwd)"
```

例如：

```bash
cd /home/lb/source/myapp
bash /home/lb/tmp/claude-priv-esc-template/run-one-shot-audit.sh "$(pwd)"
```

runner 会自动：

- 使用项目目录下的 `.claude/agents/`
- 复制 schema 到 `audit/schemas/`
- 复制报告模板到 `audit/reports/`
- 顺序执行 5 个阶段
- 对每一阶段做 stop/go gate
- 生成 `scan_manifest.json`
- 把阶段日志写入 `audit/logs/`

这条命令本质上会一键调用 Claude Code 的无头模式，对目标项目发起完整扫描。

## 7. 执行顺序

默认固定顺序：

1. `route-inventory`
2. `authz-tracer`
3. `idor-checker`
4. `finding-verifier`
5. `report-normalizer`

这 5 步分别负责：

- `route-inventory`
  - 枚举接口、handler、中间件和路由组合
- `authz-tracer`
  - 沿 route -> handler -> service 追踪鉴权链路
- `idor-checker`
  - 寻找 BOLA/IDOR、owner check 缺失、tenant scope 缺失
- `finding-verifier`
  - 对高置信发现做反驳式复核，寻找 counter-evidence
- `report-normalizer`
  - 基于 verifier 结果输出最终报告

## 8. 如果你想打开 Claude Code 交互界面

如果你不想直接用无头模式，而是想先进入 Claude Code，再手工观察每一轮扫描，可以这样：

```bash
cd /path/to/your/repo
claude
```

进入后先执行：

```text
/agents
```

确认当前项目目录下的 5 个 agent 已经加载，然后再按 staged prompts 逐轮运行。

## 9. 结果怎么读

优先看这几个文件：

- `audit/reports/privilege-escalation-report.md`
- `audit/artifacts/verified_findings.json`
- `audit/artifacts/scan_manifest.json`
- `audit/reports/one-shot-run.log`

阅读顺序建议：

1. 先看最终报告
2. 再看 `verified_findings.json`，确认哪些问题真的 survived verifier
3. 最后看 `scan_manifest.json` 和 `audit/logs/`，确认有没有 repair 或阶段降级

## 10. 常用环境变量

- `MODEL`
  - 默认 `sonnet`
- `EFFORT`
  - 默认 `medium`
- `CLAUDE_PERMISSION_MODE`
  - 默认 `acceptEdits`
- `MAX_BUDGET_USD`
  - 视为整次运行总预算，runner 会均分到每一阶段
- `STAGE_MAX_BUDGET_USD`
  - 如果设置，直接作为每阶段预算上限
- `PROMPT_VERSION`
  - 默认 `v2-hardened`

更细粒度的工具权限：

- `ROUTE_ALLOWED_TOOLS`
  - 默认 `Read,Grep,Glob,Bash`
- `AUTHZ_ALLOWED_TOOLS`
  - 默认 `Read,Grep,Glob`
- `IDOR_ALLOWED_TOOLS`
  - 默认 `Read,Grep,Glob`
- `VERIFY_ALLOWED_TOOLS`
  - 默认 `Read,Grep,Glob`
- `REPORT_ALLOWED_TOOLS`
  - 默认 `Read,Glob`

## 11. 手工模式怎么跑

如果你仍想在 Claude Code 里手工逐轮运行，先在目标项目目录做项目级安装：

```bash
cd /path/to/your/repo
mkdir -p .claude/agents audit/artifacts audit/reports audit/logs audit/schemas
cp /home/lb/tmp/claude-priv-esc-template/agents/*.md .claude/agents/
cp /home/lb/tmp/claude-priv-esc-template/schemas/*.json audit/schemas/
cp /home/lb/tmp/claude-priv-esc-template/reports/privilege-escalation-report.template.md audit/reports/
```

然后按 5 轮执行，并在每一轮后做 gate。

### 第 1 轮：route inventory

使用：

`/home/lb/tmp/claude-priv-esc-template/prompts/route-inventory-run.md`

结束后校验：

```bash
python3 /home/lb/tmp/claude-priv-esc-template/scripts/validate_json_artifact.py \
  audit/schemas/routes.schema.json \
  audit/artifacts/routes.json
```

### 第 2 轮：authz tracer

使用：

`/home/lb/tmp/claude-priv-esc-template/prompts/authz-tracer-run.md`

结束后校验：

```bash
python3 /home/lb/tmp/claude-priv-esc-template/scripts/validate_json_artifact.py \
  audit/schemas/authz_map.schema.json \
  audit/artifacts/authz_map.json
```

### 第 3 轮：idor checker

使用：

`/home/lb/tmp/claude-priv-esc-template/prompts/idor-checker-run.md`

结束后校验：

```bash
python3 /home/lb/tmp/claude-priv-esc-template/scripts/validate_json_artifact.py \
  audit/schemas/idor_suspects.schema.json \
  audit/artifacts/idor_suspects.json
```

### 第 4 轮：finding verifier

使用：

`/home/lb/tmp/claude-priv-esc-template/prompts/finding-verifier-run.md`

结束后校验：

```bash
python3 /home/lb/tmp/claude-priv-esc-template/scripts/validate_json_artifact.py \
  audit/schemas/verified_findings.schema.json \
  audit/artifacts/verified_findings.json
```

### 第 5 轮：report normalizer

使用：

`/home/lb/tmp/claude-priv-esc-template/prompts/report-normalizer-run.md`

结束后校验：

```bash
python3 /home/lb/tmp/claude-priv-esc-template/scripts/validate_report.py \
  audit/reports/privilege-escalation-report.md \
  audit/reports/privilege-escalation-report.template.md
```

## 12. 总控 prompt

如果你在 Claude Code 主线程里先给一个总控任务，可以使用：

`/home/lb/tmp/claude-priv-esc-template/prompts/main-controller.md`

它会强调：

- 使用 5 个 subagent
- schema 是硬约束
- confirmed 要经过 verifier
- 主对话只保留摘要

## 13. 什么时候说明 harness 生效了

有下面这些迹象，说明这套 harness 正在工作：

- 某阶段因为 schema 不合法被拦住，而不是继续向下游传播
- 某个“高置信”问题被 verifier 降级或驳回
- `scan_manifest.json` 能清楚说明哪些阶段一次通过，哪些阶段经历过 repair
- 你能通过 `audit/logs/` 复盘每一阶段的输入输出和失败点

## 14. 结论

这套模板现在更适合做“可靠的越权扫描”，而不只是“让模型尽量去扫”。

核心思想是：

- 把中间结果结构化
- 把验证前置
- 把确认结论和发现结论解耦
- 把运行元数据留痕

这样做的目标不是让模型看起来更聪明，而是让整个扫描系统更稳定、更可复查。
