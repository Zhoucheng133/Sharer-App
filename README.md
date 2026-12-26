# Sharer-App

Also available in English. Click [HERE](/documents/en.md) to view the English version of the README

## 简介

<img src="icon/icon.png" height=100/>

![License](https://img.shields.io/badge/License-MIT-dark_green)

<a href="https://apps.microsoft.com/detail/9n4xj4w1ch2h?referrer=appbadge&mode=direct">
	<img src="https://get.microsoft.com/images/en-us%20dark.svg" width="200"/>
</a>

Sharer 可以将 Windows 或 Mac 上的文件夹共享给局域网内的浏览器和 WebDAV 客户端。移动版请查看 [Sharer Mobile](https://github.com/Zhoucheng133/Sharer-Mobile)。

在“服务器配置”中选择“网页”“WebDAV”或“同时开启”，再启动服务。首次使用默认只开启网页，之后会记住上次的选择。切换模式前请先停止服务。

- 浏览器访问 `http://192.168.1.120:8080`。
- WebDAV 客户端默认连接 `http://192.168.1.120:8080/dav`。

点击窗口右下角的齿轮可以切换语言，或开启“省略 WebDAV 地址中的 /dav”。此选项默认关闭，修改前请先停止服务。开启后，单独运行 WebDAV 时可直接连接 `http://192.168.1.120:8080`。同时开启网页和 WebDAV 时，WebDAV 仍使用 `/dav`。

请以顶部卡片显示的实际地址为准。两种服务共用分享路径、端口和访问权限。选择账号登录后，同一账号在两边使用相同的用户名、密码和读写权限。启用 WebDAV 时，用户名不能含有英文冒号。

**★ Sharer** | **[Sharer Mobile](https://github.com/Zhoucheng133/Sharer-Mobile)**

核心组件在这里：[Sharer-Core](https://github.com/Zhoucheng133/Sharer-Core)  
前端页面在这里：[Sharer-Web](https://github.com/Zhoucheng133/Sharer-Web)

## 目录

- [简介](#简介)
- [截图](#截图)
- [在你的设备上构建](#在你的设备上构建)

## 截图

### App

<img src="screenshots/cn/light.png" alt="Sharer 浅色模式" width="500"/>

### 页面

<img src="screenshots/cn/web1.png" width="600"/>

<img src="screenshots/cn/web2.png" width="600"/>

<img src="screenshots/cn/web3.png" width="600"/>

## 在你的设备上构建

仓库不再包含预编译的动态库。构建 Flutter 应用前，请先从源码生成动态库。

两个平台都需要 Git、Go（版本见 `core/go.mod`）、Node.js 22、Bun 1.4.4 和 Flutter 3.41.6。首次克隆后，在项目根目录运行 `git submodule update --init --recursive`。

### macOS ARM64

安装 Xcode 及命令行工具，在项目根目录执行：

```bash
./rebuild-core.sh
flutter build macos
```

### Windows x64

安装 Visual Studio 的「使用 C++ 的桌面开发」工作负载，以及用于编译 Go 动态库的 64 位 MinGW-w64。将 MinGW-w64 的 `bin` 目录加入 `PATH`，确保终端可以运行 `gcc` 和 `objdump`。在项目根目录执行：

```powershell
.\rebuild-core.bat
flutter build windows
```

两个脚本都会先构建网页前端，再将网页资源嵌入本平台的动态库。macOS 生成 `macos/libserver.dylib`，Windows 生成 `windows/libserver.dll`。更新核心或网页前端后，请重新运行对应脚本，成功后再构建应用。
