# Harness Engineering 介绍

更新时间：2026-03-26

## 什么是 Harness Engineering

如果这里说的是 AI 圈最近很热的 `harness engineering`，它通常不是传统工业里的“线束工程”，而是指：

**给 AI agent 搭建一整套可控的运行环境，让模型能够更稳定、更可靠地完成任务。**

可以把它理解成：

```text
Agent = Model + Harness
```

这里的 `harness`，就是模型外面的那一层工程化系统。它不是单一提示词，而是一整套约束、工具和反馈机制。

## Harness 一般包含什么

- 上下文：系统提示词、项目文档、`AGENTS.md`、知识库、长期记忆
- 工具：shell、浏览器、MCP、内部 API、数据库访问能力
- 约束：权限控制、审批流程、架构规范、代码风格、沙箱限制
- 反馈：测试、lint、CI、eval、日志、trace
- 编排：sub-agents、hooks、重试、回退、任务拆分

## 为什么现在这么火

过去很多人把重点放在 `prompt engineering`，希望通过改提示词让模型表现更好。但在 agent 场景里，大家越来越发现一个现实：

**很多问题并不是模型“不会写”，而是模型“容易跑偏、忘规则、不会验证自己是否做对了”。**

所以行业关注点开始转向：

- 怎样把正确的上下文在正确时间给到模型
- 怎样让模型拥有合适的工具，而不是乱用工具
- 怎样在执行过程中加入检查和回路
- 怎样让 agent 的错误变得可发现、可约束、可复现

换句话说，重点正在从“让模型更聪明”转向“让系统更可靠”。

## 它和 Prompt Engineering、Context Engineering 的区别

### Prompt Engineering

主要关注提示词怎么写。

### Context Engineering

范围更大，关注怎样把最有效的信息送进模型的上下文窗口，包括检索、记忆、历史状态、结构化输入等。

### Harness Engineering

更偏运行时和系统工程，关注：

- 如何给 agent 增加能力
- 如何把项目知识稳定注入进去
- 如何通过工具、规则和反馈提高成功率
- 如何减少上下文污染和无效历史

可以把它看成 **context engineering 的一个更工程化、更偏 agent runtime 的子集**。

## 一句话理解

如果说 prompt engineering 是“教模型怎么回答”，那么 harness engineering 更像是：

**给模型配工作台、工具箱、安全规则和验收流程。**

## 对工程师意味着什么

在 AI agent 越来越常见的开发环境里，工程师的角色也在变化：

- 少一些“亲手写每一行代码”
- 多一些“定义目标、拆解任务、设计约束、建立验证闭环”
- 更像是在带一个速度很快、能力很强、但仍会犯错的初级工程师团队

这也是为什么很多人会说，未来一段时间里，优秀工程师的重要能力之一，不只是写代码，而是**设计 agent 的工作环境**。

## 目前这个概念还在演化

`harness engineering` 还是一个很新的业界术语，定义还没有完全统一。不同团队会把它和 `context engineering`、`agent engineering`、`runtime engineering` 部分重叠使用。

但几家的共同观点已经很明确：

**不要只迷信更强的模型，而要通过工程化手段把 agent 驯服成一个稳定的系统。**

## 参考资料

- [OpenAI: Harness engineering: leveraging Codex in an agent-first world](https://openai.com/index/harness-engineering/)
- [Mitchell Hashimoto: My AI Adoption Journey](https://mitchellh.com/writing/my-ai-adoption-journey)
- [LangChain: The Anatomy of an Agent Harness](https://blog.langchain.com/the-anatomy-of-an-agent-harness/)
- [HumanLayer: Skill Issue: Harness Engineering for Coding Agents](https://www.humanlayer.dev/blog/skill-issue-harness-engineering-for-coding-agents)
