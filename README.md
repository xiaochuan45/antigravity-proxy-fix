# Antigravity Proxy Fix

适用于 Windows 上通过默认路径为当前用户安装的 Google Antigravity。浏览器完成 Google 授权后，Antigravity 后台需要再向 Google 交换登录凭据。如果后台直连超时，可以用这个工具让它使用电脑上已有的 HTTP 代理。

## 使用

安装 Node.js 22 或更新版本和 pnpm，然后在仓库目录运行下列命令。默认读取已启用的 Windows 手动代理，只接受环回地址。

~~~powershell
pnpm install
pnpm run fix install
pnpm run fix status
~~~

也可以指定已有代理的地址和端口。

~~~powershell
pnpm run fix install --proxy http://127.0.0.1:10808
~~~

安装后，完全退出正在运行的 Antigravity。从桌面或开始菜单打开 **Antigravity (Proxy)**，再完成 Google 登录。以该方式启动的应用及其子进程使用指定代理，OAuth 的本地回调直连。原有快捷方式、系统代理设置和应用数据保留。

## 登录后仍无法对话

先在 Antigravity 里发一条简短消息，再运行以下命令。

~~~powershell
pnpm run fix diagnose
~~~

命令只读取本机 %APPDATA%\Antigravity\logs\language_server.log 末尾最多 256 KiB，不联网、不修改设置、不打印日志原文。输出按时间顺序显示最近五组识别到的信号，连续同类信号合并。旧错误可能来自其他请求，请结合最新对话判断。

| 信号 | 下一步 |
| --- | --- |
| Connection problem | 核对代理端口和监听状态。修改启动器后需要完全退出再启动应用。 |
| Location restriction | 若出现 UNSUPPORTED_LOCATION 或 Detected location，核对[官方支持地区](https://antigravity.google/docs/faq/)和后台实际使用的线路。第三方 IP 查询结果无法代替服务端判断。 |
| Model capacity unavailable | 若提示 No capacity available for model，等待客户端自动重试或切换到账号可用的其他模型。 |
| Generation response ID | 后台记录了生成请求的响应标识，请在界面确认是否收到完整回答。 |

仅凭 HTTP 403 或 503 无法确定原因。日志缺失或没有匹配记录也不能证明连接正常。

## 作为依赖安装

有此仓库访问权的用户可以在自己的项目中安装。需要本机 Git 已能访问该仓库。

~~~powershell
pnpm add git+https://github.com/xiaochuan45/antigravity-proxy-fix.git
pnpm exec antigravity-proxy-fix install
~~~

## 移除

以下命令移除包创建的代理快捷方式和启动器。

~~~powershell
pnpm run fix uninstall
~~~
