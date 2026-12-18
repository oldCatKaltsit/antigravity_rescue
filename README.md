# Antigravity Rescue · 救活基米奈

用于 **Windows 版 Google Antigravity 桌面端**的中文 Codex 技能。适合排查网页能打开、桌面端却无法对话，或模型请求提示 `400: User location is not supported` 的情况。

仓库包含 [Codex 排障流程](SKILL.md) 和 [PowerShell 只读诊断脚本](scripts/inspect.ps1)。**不包含一键启动器、代理节点或 Antigravity CLI。**

## 安装到 Codex

在 Windows PowerShell 中运行以下命令，需要已安装 Git。

```powershell
$base = if ($env:CODEX_HOME) { $env:CODEX_HOME } else { Join-Path $HOME '.codex' }
git clone https://github.com/oldCatKaltsit/antigravity_rescue.git (Join-Path $base 'skills/antigravity-rescue')
```

重新打开 Codex，在新会话中输入以下请求。

> 用 $antigravity-rescue 检查为什么 Antigravity 网页能打开，桌面端却收到地区错误。先只读诊断，不要重启客户端或发送模型请求。

## 单独运行诊断

在仓库根目录使用 PowerShell 7 运行下列命令，无需打开 Codex。

```powershell
pwsh -NoProfile -File ./scripts/inspect.ps1
```

如果已有配套启动器，可追加 `-LauncherDir 'D:\Tools\AgyStart'`，将示例路径替换为实际目录。

| 输出 | 如何解读 |
| --- | --- |
| `SystemProxy`、`ActiveTunAdapters` | 查看系统代理与活动虚拟网卡。网卡开启并不能证明请求经过指定节点。 |
| `LocalPaths` | 核对客户端和后台进程连接的本地代理端口。两个端口可能共用同一公网出口。 |
| `LastAttempt` | 查看启动器最近一轮检测结果。没有配套日志时可能显示 `unknown`。 |
| `BackendLog` | 根据日志时间和错误类别，区分网络、地区、登录、资格与额度问题。 |

`unknown` 表示未能取得相应信息。空连接列表也可能只是采样时没有活动请求。

## 如何确认恢复

脚本只读取本机状态，不会切换节点、修改系统代理或消耗模型额度。需要进一步验证时，可让 Codex 按技能流程检查 Google 连通性和条款页地区，再通过官方 Antigravity CLI 发出短请求，并核对桌面端新对话和后台代理路径。

真实模型请求会消耗少量额度。遇到登录失效、账号资格或额度问题时，应先处理对应问题，避免反复切换节点。反馈问题时请隐去账号、订阅链接、节点凭据和令牌。
