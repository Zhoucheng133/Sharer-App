# Sharer-App

Also available in English. Click [HERE](/documents/en.md) to view the English version of the README

## 简介

<img src="icon/icon.png" height=100/>

![License](https://img.shields.io/badge/License-MIT-dark_green)

<a href="https://apps.microsoft.com/detail/9n4xj4w1ch2h?referrer=appbadge&mode=direct">
	<img src="https://get.microsoft.com/images/en-us%20dark.svg" width="200"/>
</a>

这是一个用于将本机（Windows & Mac）作为文件服务器的App，可以在局域网内用各种设备通过网页访问，如果你要查找移动版本，应该访问[Sharer Mobile](https://github.com/Zhoucheng133/Sharer-Mobile)仓库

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

### 动态库

如果你需要手动构建Sharer-Core的动态库，你可以查看本项目的`core`子模块查看  
本项目中已经包含Windows和macOS的二进制动态库，位于`windows/libserver.dll`和`macos/libserver.dylib`中，如果你想要手动构建，替换它们即可

### App

你需要在你的设备上安装Flutter (本项目使用的Flutter `3.41`)

```bash
# 构建macOS App
flutter build macos

# 构建Windows App
flutter build windows
```

