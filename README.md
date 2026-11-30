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
