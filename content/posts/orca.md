---
title: Orca 极简入门指南-避坑版
heading:  Orca 新手极简入门指南教程
date: 2026-12-15T01:25:16.246Z
tags: 
categories: ["code"]
Description:  orca极简操作指南教程，避坑版
---
## 前言

[Orca](https://orca.dev/) 是一个 AI Agent 统一工作台，可运行和编排 Agent。可以简单理解成 Orca 提供了一套「消息总线 + 执行调度 + 事件触发」：

- **消息总线**：连接各个 Agent 的高速公路，负责传递任务、交接说明和结果。协作时，Agent 可根据需求把其他 Agent 所需信息传递给对方。
- **执行调度**：提供一套调用其他 Agent 的接口，以便 AI Agent 可互相调用，并跟踪任务状态和结果。
- **事件触发**：负责在交办消息、回复或 `worker_done` 到达时唤醒对应的会话。

**功能举例**：

- 在同一个窗口让不同 AI Agent 协作，比如小问题让 zcode 修复，让 codex review，不用来回切窗口和拷贝上下文信息；
- A 把任务做到一半，额度没了，转给 B 接着做，之前在聊天框聊的要求（上下文）不丢失；
- 可以直接搜索所有 AI Agent 的对话记录；
- 熟悉了以后可以借助 bot 来编排重复性的工作，让一堆 AI Agent 互相协作。


## 安装 Orca

[Orca](https://orca.dev/) 仅支持 CLI（Command-Line Interface，命令行界面）形态的 AI agent （常见的代码类 Agent 几乎都提供 cli ），安装前可提前检查自己使用的 ai agent 下是否有 cli 工具。

>注：Orca 不支持纯 GUI 的 agent，及在 VS Code、Xcode、Android Studio 中的插件形态 agent。

1. 在 [orca 官网](https://orca.dev/) 下载桌面版和移动端版本并安装
2. 模式选聊天，关掉 Yolo 模式，权限选「请求批准」
3. 设置 - 初始设置 - 移动端 - 链接方式 ，勾选 Orca Relay - 登录后点击 生成二维码，手机 app 扫码
4. 在“设置”>“隐私与安全”>“隐私与遥测”中，关掉“共享匿名使用数据”，不影响任何功能

对于已安装 cli 的智能体，Orca 安装完之后默认自动识别并配置，可直接使用。对于没有默认安装 cli 的桌面 agent 需要自行安装。


## 安装 CLI

部分桌面（GUI）Agent （如 Zcode、WorkBuddy 桌面版）安装的时候不会自动安装 cli ，需要手动安装。

> 即使桌面版已经登录，cli 安装后也需要在 cli 使用命令登录一次。

### 安装 zcode cli

[Zcode](https://github.com/zai-org/ZCode/blob/main/apps/zcode-cli/docs/usage/README.md) 不提供可直接安装的二进制包，需要从源码构建安装，可直接让 AI 带为安装。参考提示词：

```markdown
我需要让 Zcode 接入 Orca ，请参考 [zcode cli 文档](https://github.com/zai-org/ZCode/blob/main/apps/zcode-cli/docs/usage/01-quickstart.md) 帮我在我电脑上安装。 如需下载源码，请下载到 /Users/sxy/projects/ 目录下
```

注：[因 Zcode cli](https://github.com/zai-org/feedback/issues/286) 不支持 Agent Client Protocol (ACP 协议)，Orca 对 ZCode 提供的是终端集成，只能使用 TUI 界面进行交互，无法使用[原生聊天模式](https://orca.dev/docs/agents/native-chat)。

### 安装 WorkBuddy cli

[WorkBuddy](https://www.workbuddy.ai/docs/zh/cli/installation)  官方提供 cli 的二进制安装包，可直接使用命令安装 

```bash
npm install -g @tencent-ai/codebuddy-code
codebuddy --version
```

### 其他 cli

[Copilot CLI](https://docs.github.com/en/copilot/how-tos/copilot-cli/set-up-copilot-cli/install-copilot-cli)
```bash
# 1. 
npm install -g @github/copilot
# update
# copilot update
```

[OpenCode 2](https://opencode.ai/docs/)
```bash
curl -fsSL https://opencode.ai/v2/install | bash
```



### 刷新让 Orca 支持新的 cli

安装完成后可完全退出 Orca 或者依次点击：设置、AI 能力、智能体、已安装、刷新，让 Orca 重新识别支持的 agent 。


## 自定义 AI agent

对于部分有具有 CLI 但官方没有默认支持的 AI Agent （如 DevEco Code）可通过配置快捷命令来支持。

依次点击：设置、工作流程、快捷命令、添加命令，名称填 `DevEco Code`，命令填 `deveco`。以后从 worktree 的 **Quick Commands** 菜单选它，Orca 会在当前 worktree 新开终端。 [Orca Quick Commands 文档](https://orca.dev/docs/terminal#quick-commands)

PS：快捷命令目前不支持默认的聊天模式。虽然 DevEco Code 已提供 `deveco acp`，但当前 Orca 版本还没有自定义 ACP Agent 的注册入口。现阶段用 Quick Commands 就能在 Orca 里使用 DevEco Code 的交互界面。 [Orca 自定义 ACP 功能跟踪](https://github.com/stablyai/orca/issues/38083)

PS2：DevEco Code 是基于 opencode 改的，如果不使用 opencode ，那可以用它的槽位来间接实现聊天模式。但这种假装是 opencode 的方式有很多兼容问题，不推荐普通用户使用。


## 关于Project/Worktree/Agent/Bot

| 概念         | 说明                                                                                                                                                                                       |
| ------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| **Project**  | 一般一个 git 仓库对应一个项目。对于改一个项目需要同时改另外多个项目时，可建立 Orca Multi-Repo Project。比如同时有 Android、鸿蒙、后端的产品。                                              |
| **Worktree** | 当需要多个 Agent 修改同一个项目时，可独立检出一份独立的代码（类似复制一份代码）                                                                                                            |
| **Agent**    | 实际干活的 AI 工具，如 Codex、OpenCode、Zcode 等                                                                                                                                           |
| **Bot**      | 有名字、职责和记忆的长期入口。它选用一个 Agent 作为运行引擎，可以接收聊天、定时任务或 GitHub 等外部事件，再按需派 worker（其他 Agent/Bot） 去项目里做事。一个 Bot 可以按职责服务多个项目。 |


[创建多仓库项目](https://api.onorca.dev/docs/model/multi-repo-projects#creating-a-multi-repo-project) 步骤：
1. 用 **Add Project** 添加一个 git 仓库作为主仓库；
2. 在 **Project Settings → Repositories & folders → Add** 加入其余相关的仓库



## 小试牛刀

1. 点击左侧导航栏的 项目 -> 添加项目 -> 浏览文件夹 ，进入项目的聊天框
2. 发送提示词

```bash
我需要修改 xxxx，要求 1、2、3。本次需求派活给 zcode 实现，你不要改代码，完成后 review 即可。zcode 使用 GLM-5.3-Flash 模型，思考强度 最高，请直接在 dev 分支修改。
```



## 瞎说几句

很多新手上来就照着“大 V”的教程配置一堆 bot，有按岗位配置的，像个真人团队；有按数据权限配的，看似高级。配完发现还是无从下手。

比如网上按真实公司岗位配了一堆总监、总管、经理、xx 师。还比如刘小排在  x 上写 《[Orca 的 Bot，不是用来写代码的](https://x.com/bourneliu66/status/2132331694195920914) 》建议按权限划分：代码 Bot、数据 Bot、运维 Bot、外联 Bot，看似高级，虽然比职位架构也更接近实际需求，但很可能根本不适合你。

比如`代码 Bot`是：负责写代码？Review？责架构分析？合并代码？

这些任务的权限和工作标准可能完全不同。
- 一个拥有代码修改权限的 Bot，不应该默认拥有代码合并权限。
- 让`代码 Bot`写完代码再自己 Review，容易出现自我合理化：它会倾向于认可自己刚刚做出的设计。

我的建议是：**以前怎么用就怎么用，用的过程成一边用一边测试一边配置，宁可从少到多**。而不是配一堆 bot 发现不合适，token 账单起飞，结果还不好。

当自己出现“重复性”工作时，感觉烦了，工作流效率低了，想降低人的参与度了，就知道怎么优化了，实在不知道怎么优化工作流，就直接在 Orca 问 AI，比如：

```text
你能使用 Orca 搜索我在各大 Agent 的对话记录吗？然后分析我的工作内容有没有什么可以基于 Orca 优化的工作流？
```

都 AI 时代了，也不用逐页去阅读官方 [use cases](https://orca.dev/docs/bots/use-cases) 之类的文档了。AI 给建议时让它给出实际的出处和参考文档即可。

每个人的 Agent 额度不同，使用的 AI  平台不同，参与项目的难度也不同，每个人愿意参与决策的程度也不同，工作流自然也不同，没有放之四海而皆准的配置方法。

Orca 核心是跨 Agent 协作，提高人的效率而生的。如果理解了**前言**中关于 Bot、Project、Worker（Agent）、Worktree 等能力及局限，那么才知道怎么编排这几项能力进入自己的工作流。

Orca 提供了任务入口（Bot、Project、Worker、Worktree），实际执行者（Bot、Worker），工作环境（Worktree），以及互相调用的底层能力。这些组件不是一层一层依赖关系，而是可以任意组合的，所以能做到千人千面，适配灵活多变的工作。重要的不是配几个 Bot，重要的是理解它们之前的关系后，把它们按自己需要编排进自己的工作流。

比如，当你的工作派发经常需要在提示词放一些固定的流程、固定的要求、固定的偏好，那就可以让 bot 来抽离这一层，bot 是有记忆能力的 Agent。

**先用起来，用的过程慢慢探索和打磨**。慢慢的，你会发现还是自己配置的方案最好用。

