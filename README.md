# 高级自动化签到

目标：用 AutoHotkey v2 控制电脑微信，自动打开影视飓风 Club 小程序，进入签到页并完成或确认当天签到。

这个方案不破解微信登录，也不直接伪造小程序登录态；它走的是“像人一样操作电脑微信”的路线。只要电脑微信本身登录态还在，理论上就可以让小程序自然获得新 token，再继续签到。

## 当前流程

1. 打开电脑微信主窗口。
2. 点击搜索框，输入影视飓风。
3. 点击影视飓风 Club 小程序入口。
4. 如果出现新人弹窗，先关闭或领取。
5. 点击底部“我的”。
6. 下滑到“便捷跳转”。
7. 点击“日历签到”。
8. 如果显示“今日已签到”，直接结束；否则点击签到按钮。

## 目录

- `流程截图/`：你提供的人工流程截图。
- `assets/images/`：给 AHK `ImageSearch` 用的小图素材。
- `src/wechat_sign_automation.ahk`：主自动化脚本，支持 GUI 和命令行。
- `tools/capture_screen.ps1`：截图辅助脚本。
- `runtime/`：运行截图和日志，已忽略不提交。
- `wechat_sign_config.ini`：本机配置，自动生成，已忽略不提交。

## 常用命令

```powershell
AutoHotkey64.exe "E:\AI_Project\Auto-Sign\高级自动化签到\src\wechat_sign_automation.ahk" check-assets
AutoHotkey64.exe "E:\AI_Project\Auto-Sign\高级自动化签到\src\wechat_sign_automation.ahk" prepare
AutoHotkey64.exe "E:\AI_Project\Auto-Sign\高级自动化签到\src\wechat_sign_automation.ahk" screenshot
AutoHotkey64.exe "E:\AI_Project\Auto-Sign\高级自动化签到\src\wechat_sign_automation.ahk" test-images
AutoHotkey64.exe "E:\AI_Project\Auto-Sign\高级自动化签到\src\wechat_sign_automation.ahk" run
```

直接双击 `src/wechat_sign_automation.ahk` 会打开一个简单 GUI，可以手动点按钮测试。
