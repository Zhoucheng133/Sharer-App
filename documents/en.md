# Sharer-App

[简体中文](../README.md)

## Introduction

<img src="../icon/icon.png" height=100/>

![License](https://img.shields.io/badge/License-MIT-dark_green)

<a href="https://apps.microsoft.com/detail/9n4xj4w1ch2h?referrer=appbadge&mode=direct">
  <img src="https://get.microsoft.com/images/en-us%20dark.svg" width="200"/>
</a>

Sharer turns your Windows PC or Mac into a file server. Other devices on the same local network can access your files through a browser or WebDAV client. For the mobile version, see [Sharer Mobile](https://github.com/Zhoucheng133/Sharer-Mobile).

Choose **Web**, **WebDAV**, or **Both** under Server settings before starting. Sharer defaults to Web and remembers your selection. Stop the server before switching modes.

- Open `http://192.168.1.120:8080` in a browser.
- By default, connect to `http://192.168.1.120:8080/dav` in a WebDAV client.

Use the gear in the lower-right corner to change the language or turn on **Omit /dav from the WebDAV address**. This option is off by default. Stop the server before changing it. When enabled, **WebDAV** mode uses `http://192.168.1.120:8080`. In **Both** mode, WebDAV always uses `/dav`.

Use the addresses on your server card. Both services share the folder, port, accounts, passwords and permissions. When WebDAV is enabled, usernames cannot contain a colon.

**★ Sharer** | **[Sharer Mobile](https://github.com/Zhoucheng133/Sharer-Mobile)**

[Sharer-Core](https://github.com/Zhoucheng133/Sharer-Core) provides the server.
[Sharer-Web](https://github.com/Zhoucheng133/Sharer-Web) provides the web interface.

## Table of Contents

- [Introduction](#introduction)
- [Screenshots](#screenshots)
- [Build on Your Device](#build-on-your-device)

## Screenshots

### App

<img src="../screenshots/en/light.png" alt="Sharer in light mode" width="500"/>

### Web Page

<img src="../screenshots/en/web1.png" width="600"/>

<img src="../screenshots/en/web2.png" width="600"/>

<img src="../screenshots/en/web3.png" width="600"/>

## Build on Your Device

The repository no longer includes prebuilt Sharer-Core libraries. Build the native library for your platform before building the Flutter app.

Both platforms require Git, Go (see `core/go.mod` for the version), Node.js 22, Bun 1.4.4, and Flutter 3.41.6. After cloning the repository, run `git submodule update --init --recursive` from the project root.

### macOS ARM64

Install Xcode and its Command Line Tools, then run these commands from the project root.

```bash
./rebuild-core.sh
flutter build macos
```

### Windows x64

Install Visual Studio with the **Desktop development with C++** workload. Install 64-bit MinGW-w64 to compile the Go library and add its `bin` directory to `PATH` so that `gcc` and `objdump` are available in your terminal. Run these commands from the project root.

```powershell
.\rebuild-core.bat
flutter build windows
```

Each script builds the web frontend and embeds it in the native library for your platform. The macOS script creates `macos/libserver.dylib`, and the Windows script creates `windows/libserver.dll`. After updating Sharer-Core or the web frontend, rerun the script for your platform and make sure it succeeds before rebuilding the app.
