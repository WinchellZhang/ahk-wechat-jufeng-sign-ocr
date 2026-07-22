#Requires AutoHotkey v2.0
#SingleInstance Force

global AppTitle := "Advanced Auto Sign"
global ProjectDir := RegExReplace(A_ScriptDir, "\\src$")
global ImageDir := ProjectDir "\assets\images"
global RuntimeDir := ProjectDir "\runtime"
global CaptureDir := RuntimeDir "\captures"
global LogFile := RuntimeDir "\automation.log"
global ActionWindowStatePath := RuntimeDir "\action_window.ini"
global ConfigPath := ProjectDir "\wechat_sign_config.ini"
global CliMode := A_Args.Length > 0
global Config := ""
global AssistMode := false
global ContinueRequested := false
global AbortRequested := false
global RestartRequested := false
global RestartStep := 1
global CurrentStep := 0
global OperationIndex := 0
global PathGui := ""
global WindowOutlineGui := ""
global UiOutlineGui := ""
global ConsoleGui := ""
global ConsoleEdit := ""

Main()

Main() {
    global
    DirCreate(RuntimeDir)
    DirCreate(CaptureDir)
    DirCreate(ImageDir)
    Config := LoadConfig(ConfigPath)
    LoadLastActionWindowRect()
    Log("script started")

    if A_Args.Length {
        switch A_Args[1] {
            case "prepare":
                PrepareWeChat()
            case "screenshot":
                PrepareWeChat()
                CaptureScreen("manual")
            case "check-assets":
                CheckAssets()
            case "test-images":
                TestImages()
            case "list-windows":
                ListWeChatWindows()
            case "debug-restart-parse":
                DebugRestartParse()
            case "debug-fallback-points":
                DebugFallbackPoints()
            case "debug-log-window-parse":
                DebugLogWindowParse()
            case "run":
                RunFlow()
            case "assist":
                AssistMode := true
                ShowConsole()
                RunAssistLoop()
                WaitForAssistExit()
            default:
                PrintHelp()
        }
        ExitApp(0)
    }

    ShowGui()
}

ShowGui() {
    global
    appGui := Gui("+AlwaysOnTop", AppTitle)
    appGui.SetFont("s10", "Microsoft YaHei UI")
    appGui.AddText("w420", "Advanced Auto Sign")
    appGui.AddText("w420", "AHK controls desktop WeChat with image matching.")
    appGui.AddButton("w200 h32", "Prepare WeChat").OnEvent("Click", (*) => PrepareWeChat())
    appGui.AddButton("x+10 w200 h32", "Screenshot").OnEvent("Click", (*) => CaptureScreen("manual"))
    appGui.AddButton("xm w200 h32", "Check Assets").OnEvent("Click", (*) => CheckAssets())
    appGui.AddButton("x+10 w200 h32", "Test Images").OnEvent("Click", (*) => TestImages())
    appGui.AddButton("xm w200 h32", "Run Flow").OnEvent("Click", (*) => RunFlow())
    appGui.AddButton("x+10 w200 h32", "Assist Run").OnEvent("Click", (*) => StartAssistRun())
    appGui.AddButton("xm w200 h32", "Open Images").OnEvent("Click", (*) => Run(ImageDir))
    appGui.Show()
}

StartAssistRun() {
    global
    AssistMode := true
    ShowConsole()
    RunAssistLoop()
}

PrintHelp() {
    text := "Commands:`n"
        . "  prepare`n"
        . "  screenshot`n"
        . "  check-assets`n"
        . "  test-images`n"
        . "  list-windows`n"
        . "  debug-restart-parse`n"
        . "  debug-fallback-points`n"
        . "  debug-log-window-parse`n"
        . "  run`n"
        . "  assist"
    Output(text)
}

RequiredImages() {
    return [
        "wechat_search_box.png",
        "jufeng_club_entry.png",
        "my_tab.png",
        "calendar_sign_entry.png",
        "today_signed.png"
    ]
}

OptionalImages() {
    return [
        "new_user_popup_close.png",
        "new_user_popup_claim.png",
        "sign_button.png",
        "sign_success.png"
    ]
}

RunAssistLoop(startStep := 1) {
    global
    RestartStep := startStep
    loop {
        RestartRequested := false
        try {
            RunFlow(RestartStep)
            return
        } catch as err {
            if err.Message = "__RESTART_FLOW__" {
                ConsoleLog("准备从第 " RestartStep " 步重新开始。")
                continue
            }
            Fail(err.Message)
            return
        }
    }
}

RunFlow(startStep := 1) {
    global
    try {
        signPageCapture := ""
        state := ""

        if startStep <= 1 {
            Step("准备微信窗口 → 居中显示 → 校验窗口大小。请关闭或移开挡住微信的其它弹窗。", 1)
            if !PrepareWeChat() {
                return
            }
            CaptureScreen("before_run")
        }

        if startStep <= 2 {
            Step("点击微信左上角搜索框 → 输入中文搜索关键词：" Config.SearchKeyword, 2)
            if ClickImage("wechat_search_box.png", "WeChat search box", true) {
                Sleep(300)
                Send("^a")
                SendText(Config.SearchKeyword)
                Sleep(Config.StepDelayMs)
            }
        }

        if startStep <= 3 {
            Step("点击搜索结果里的影视飓风 Club 小程序入口 → 等待小程序加载。请确认入口已经显示。", 3)
            if ClickImage("jufeng_club_entry.png", "JuFeng Club entry", true) {
                Sleep(Config.PageLoadMs)
                UseMiniProgramWindow(true)
                CaptureScreen("after_open_mini_program")
            }
        }

        if startStep >= 4 {
            UseMiniProgramWindow(false)
        }

        if startStep <= 4 {
            Step("检测新人弹窗 → 有关闭按钮就关闭 → 有领取按钮就领取 → 没有则跳过。", 4)
            if ClickImage("new_user_popup_close.png", "new user popup close", false) {
                Sleep(Config.StepDelayMs)
            } else if ClickImage("new_user_popup_claim.png", "new user popup claim", false) {
                Sleep(Config.StepDelayMs)
            }
        }

        if startStep <= 5 {
            Step("点击底部“我的”标签 → 等待页面稳定。请确认小程序页面已加载完成。", 5)
            ClickImage("my_tab.png", "My tab", true)
            Sleep(Config.StepDelayMs)
        }

        if startStep <= 6 {
            Step("向下滚动 → 寻找“便捷跳转 / 日历签到”区域。", 6)
            Send("{WheelDown " Config.ScrollNotches "}")
            Sleep(Config.StepDelayMs)
        }

        if startStep <= 7 {
            Step("点击“日历签到”入口 → 等待签到页加载。请确认入口可见。", 7)
            ClickImage("calendar_sign_entry.png", "calendar sign entry", true)
            Sleep(Config.PageLoadMs)
            signPageCapture := CaptureScreen("after_open_sign_page")
        }

        if startStep <= 8 {
            Step("图片识别 + OCR 文字识别 → 合并判断当前签到状态。", 8)
            if !signPageCapture {
                signPageCapture := CaptureScreen("restart_sign_page")
            }
            state := DecideSignState(signPageCapture)
        }
        if state.Status = "signed" {
            Output("Already signed today. Evidence: " state.Evidence)
            return
        }

        if !IsObject(state) {
            signPageCapture := CaptureScreen("restart_before_sign_click")
            state := DecideSignState(signPageCapture)
        }
        Step("如果图片或 OCR 判断需要签到 → 尝试点击签到按钮。当前 sign_button.png 还可能缺素材。", 9)
        if state.Status = "needs_sign" && ClickImage("sign_button.png", "sign button", false) {
            Sleep(Config.PageLoadMs)
            afterSignCapture := CaptureScreen("after_sign_click")
            afterState := DecideSignState(afterSignCapture)
            Output("Clicked sign button. After-click state: " afterState.Status ". Evidence: " afterState.Evidence)
            return
        }

        Fail("Sign page opened, but image + OCR could not safely decide the next click. Evidence: " state.Evidence)
    } catch as err {
        if err.Message = "__RESTART_FLOW__" {
            throw err
        }
        Fail(err.Message)
    }
}

ShowConsole() {
    global
    if IsObject(ConsoleGui) {
        ConsoleGui.Show()
        return
    }
    ConsoleGui := Gui("+AlwaysOnTop", AppTitle " Console")
    ConsoleGui.SetFont("s10", "Microsoft YaHei UI")
    ConsoleGui.AddText("w620", "辅助模式：按 C/F8 继续，R 重跑，F9 记录鼠标位置，Esc 中止。")
    ConsoleEdit := ConsoleGui.AddEdit("w620 h300 ReadOnly -Wrap")
    ConsoleGui.Show()
    Hotkey("c", (*) => RequestContinue(), "On")
    Hotkey("F8", (*) => RequestContinue(), "On")
    Hotkey("r", (*) => RequestRestart(), "On")
    Hotkey("F9", (*) => RecordMousePosition(), "On")
    Hotkey("Esc", (*) => RequestAbort(), "On")
    ConsoleLog("辅助模式已启动。")
}

ConsoleLog(message) {
    global
    Log(message)
    if IsObject(ConsoleEdit) {
        ConsoleEdit.Value .= FormatTime(, "HH:mm:ss") "  " message "`r`n"
        SendMessage(0x0115, 7, 0, ConsoleEdit.Hwnd)
    }
}

RequestContinue() {
    global
    ContinueRequested := true
}

RequestRestart() {
    global
    prompt := "输入要从哪一步重新开始：`n`n" GetStepCatalog()
    answer := InputBox(prompt, AppTitle " Restart", "w520 h360", CurrentStep ? CurrentStep : 1)
    if answer.Result != "OK" {
        ConsoleLog("已取消选择重跑步骤，流程保持暂停。")
        return
    }
    selectedStep := ParseRestartStep(answer.Value)
    if selectedStep < 1 || selectedStep > 9 {
        MsgBox("步骤号必须是 1 到 9。", AppTitle, "Icon!")
        return
    }
    RestartStep := selectedStep
    RestartRequested := true
    ContinueRequested := true
}

ParseRestartStep(value) {
    cleanedValue := Trim(value)
    if !RegExMatch(cleanedValue, "\d+", &matchInfo) {
        return 0
    }
    try {
        return Integer(matchInfo[0])
    } catch {
        return 0
    }
}

DebugRestartParse() {
    samples := ["1", "3", "第3步", "Step 4", "abc", "", "10"]
    report := "Restart parse self-test:`n"
    for sample in samples {
        report .= "  [" sample "] => " ParseRestartStep(sample) "`n"
    }
    Output(report)
}

DebugFallbackPoints() {
    rect := GetActionWindowRect()
    myTarget := GetFallbackClickTarget("my_tab.png")
    entryTarget := GetFallbackClickTarget("jufeng_club_entry.png")
    report := "Fallback point self-test:`n"
        . "  action rect=" rect.X "," rect.Y "," rect.W "," rect.H "`n"
        . "  jufeng fallback=" entryTarget.X "," entryTarget.Y "`n"
        . "  my tab fallback=" myTarget.X "," myTarget.Y "`n"
    Output(report)
}

DebugLogWindowParse() {
    ok := LoadActionWindowRectFromLog(&x, &y, &w, &h)
    Output("Log window parse: ok=" ok " rect=" (ok ? x "," y "," w "," h : "none"))
}

RequestAbort() {
    global
    AbortRequested := true
    ContinueRequested := true
}

RecordMousePosition() {
    global
    MouseGetPos(&mouseX, &mouseY, &hwnd)
    rect := GetActionWindowRect()
    relX := mouseX - rect.X
    relY := mouseY - rect.Y
    title := ""
    exeName := ""
    mouseRectText := "unknown"
    try title := WinGetTitle("ahk_id " hwnd)
    try exeName := WinGetProcessName("ahk_id " hwnd)
    try {
        WinGetPos(&mx, &my, &mw, &mh, "ahk_id " hwnd)
        mouseRectText := mx "," my "," mw "," mh
    }
    message := "F9 鼠标位置：screen=" mouseX "," mouseY
        . " | relativeToActionWindow=" relX "," relY
        . " | actionWindow=" rect.X "," rect.Y "," rect.W "," rect.H
        . " | underMouseRect=" mouseRectText
        . " | underMouseExe=" exeName
        . " | underMouseTitle=" title
    ConsoleLog(message)
}

Step(message, stepNo := 0) {
    global
    if !AssistMode {
        return
    }
    CurrentStep := stepNo
    ContinueRequested := false
    RestartRequested := false
    ConsoleLog("第 " stepNo " 步：" message)
    ConsoleLog("等待 C/F8 继续，R 选择步骤重跑，F9 记录鼠标位置...")
    while !ContinueRequested {
        Sleep(80)
    }
    if AbortRequested {
        throw Error("User aborted assisted run.")
    }
    if RestartRequested {
        throw Error("__RESTART_FLOW__")
    }
    ConsoleLog("继续执行。")
}

GetStepCatalog() {
    return "1. 准备微信窗口 / 居中 / 校验大小`n"
        . "2. 点击搜索框并输入中文关键词`n"
        . "3. 点击影视飓风 Club 小程序入口`n"
        . "4. 处理新人弹窗`n"
        . "5. 点击底部“我的”`n"
        . "6. 下滑到日历签到区域`n"
        . "7. 点击日历签到入口`n"
        . "8. 图片 + OCR 判断签到状态`n"
        . "9. 尝试点击签到按钮"
}

WaitForAssistExit() {
    global
    if !AssistMode {
        return
    }
    ConsoleLog("流程已停止。按 R 选择步骤重跑，按 Esc 关闭辅助控制台。")
    ContinueRequested := false
    while !AbortRequested {
        if RestartRequested {
            RestartRequested := false
            ConsoleLog("从第 " RestartStep " 步重新启动。")
            RunAssistLoop(RestartStep)
            ConsoleLog("流程已停止。按 R 选择步骤重跑，按 Esc 关闭辅助控制台。")
        }
        Sleep(120)
    }
}

PrepareWeChat() {
    global
    loop Config.LoginRetryCount {
        hwnd := FindWeChatWindow()
        if !hwnd && FileExist(Config.WeChatExe) {
            Run(Config.WeChatExe)
            Sleep(Config.StartupWaitMs)
            hwnd := FindWeChatWindow()
        }
        if !hwnd {
            Fail("No visible WeChat window found.")
            return false
        }

        Sleep(800)
        refreshedHwnd := FindWeChatWindow()
        if refreshedHwnd {
            hwnd := refreshedHwnd
        }
        if !WinExist("ahk_id " hwnd) {
            Log("warning: WeChat window handle disappeared, retrying.")
            continue
        }

        try WinActivate("ahk_id " hwnd)
        if !WinWaitActive("ahk_id " hwnd, , 5) {
            Log("warning: could not activate WeChat window, continuing with hwnd=" hwnd)
        }
        try WinRestore("ahk_id " hwnd)
        pos := CenterWindowRect(Config.WindowW, Config.WindowH)
        try {
            WinMove(pos.X, pos.Y, Config.WindowW, Config.WindowH, "ahk_id " hwnd)
        } catch as err {
            Log("warning: could not move WeChat window, retrying. " err.Message)
            continue
        }
        Sleep(500)
        if VerifyWeChatWindowRect(hwnd) {
            Log("prepared hwnd=" hwnd " centered=" Config.SearchX "," Config.SearchY "," Config.SearchW "," Config.SearchH)
            return hwnd
        }
        if !AssistMode || A_Index >= Config.LoginRetryCount {
            return false
        }
        Step("微信当前像是登录窗口或不可调节小窗 → 请先完成登录并打开正常微信主窗口 → 按 C/F8 后重试居中和尺寸校验。", 1)
    }
    return false
}

CenterWindowRect(width, height) {
    left := 0
    top := 0
    right := A_ScreenWidth
    bottom := A_ScreenHeight
    try {
        MonitorGetWorkArea(1, &left, &top, &right, &bottom)
    }
    workW := right - left
    workH := bottom - top
    x := left + Floor((workW - width) / 2)
    y := top + Floor((workH - height) / 2)
    x := Max(left, Min(x, right - width))
    y := Max(top, Min(y, bottom - height))
    return { X: x, Y: y }
}

VerifyWeChatWindowRect(hwnd) {
    global
    WinGetPos(&x, &y, &w, &h, "ahk_id " hwnd)
    tolerance := Config.WindowSizeTolerance
    sizeOk := Abs(w - Config.WindowW) <= tolerance && Abs(h - Config.WindowH) <= tolerance
    insideScreen := x >= 0 && y >= 0 && x + w <= A_ScreenWidth && y + h <= A_ScreenHeight
    Config.SearchX := x
    Config.SearchY := y
    Config.SearchW := w
    Config.SearchH := h
    SaveActionWindowRect(x, y, w, h)
    message := "WeChat window actual=" x "," y "," w "," h
        . " expectedSize=" Config.WindowW "x" Config.WindowH
        . " tolerance=" tolerance
    Log(message)
    if !insideScreen {
        Output("WAIT: WeChat window is outside the screen after centering. " message)
        return false
    }
    if !sizeOk {
        Output("WAIT: WeChat window size does not match the configured size. " message
            . ". Please make sure desktop WeChat is logged in and showing the normal main window, not a login or small popup window.")
        return false
    }
    Output(message)
    return true
}

FindWeChatWindow() {
    global
    bestHwnd := 0
    bestArea := 0
    targetExe := GetConfiguredWeChatExeName()
    exeNames := targetExe ? [targetExe] : ["Weixin.exe", "Weixin2.exe", "WeChat.exe"]
    for exeName in exeNames {
        for hwnd in WinGetList("ahk_exe " exeName) {
            if WinGetMinMax("ahk_id " hwnd) != -1 {
                try {
                    WinGetPos(, , &w, &h, "ahk_id " hwnd)
                    area := w * h
                    if area > bestArea {
                        bestArea := area
                        bestHwnd := hwnd
                    }
                }
            }
        }
    }
    return bestHwnd
}

GetConfiguredWeChatExeName() {
    global
    if !Config.WeChatExe {
        return ""
    }
    SplitPath(Config.WeChatExe, &fileName)
    return fileName
}

FindMiniProgramWindow() {
    global
    bestHwnd := 0
    bestArea := 0
    for exeName in ["WeChatAppEx.exe", "Weixin.exe", "Weixin2.exe", "WeChat.exe"] {
        for hwnd in WinGetList("ahk_exe " exeName) {
            if WinGetMinMax("ahk_id " hwnd) = -1 {
                continue
            }
            try {
                title := WinGetTitle("ahk_id " hwnd)
                if !InStr(title, Config.MiniProgramTitle) {
                    continue
                }
                WinGetPos(&x, &y, &w, &h, "ahk_id " hwnd)
                area := w * h
                if area > bestArea {
                    bestArea := area
                    bestHwnd := hwnd
                }
            }
        }
    }
    if bestHwnd {
        return bestHwnd
    }
    for hwnd in WinGetList("ahk_exe WeChatAppEx.exe") {
        if WinGetMinMax("ahk_id " hwnd) = -1 {
            continue
        }
        try {
            WinGetPos(&x, &y, &w, &h, "ahk_id " hwnd)
            if w < Config.MinActionWindowW || h < Config.MinActionWindowH {
                continue
            }
            area := w * h
            if area > bestArea {
                bestArea := area
                bestHwnd := hwnd
            }
        }
    }
    return bestHwnd
}

UseMiniProgramWindow(required := true) {
    global
    hwnd := FindMiniProgramWindow()
    if !hwnd {
        if required {
            Fail("Mini program window not found: " Config.MiniProgramTitle)
        } else {
            Log("mini program window not found: " Config.MiniProgramTitle)
        }
        return false
    }
    WinGetPos(&x, &y, &w, &h, "ahk_id " hwnd)
    Config.SearchX := x
    Config.SearchY := y
    Config.SearchW := w
    Config.SearchH := h
    SaveActionWindowRect(x, y, w, h)
    rect := { X: x, Y: y, W: w, H: h }
    DrawWindowOutline(rect, "mini program window")
    Log("using mini program hwnd=" hwnd " rect=" x "," y "," w "," h)
    return hwnd
}

ListWeChatWindows() {
    report := "WeChat windows:`n"
    count := 0
    for exeName in ["WeChatAppEx.exe", "Weixin.exe", "Weixin2.exe", "WeChat.exe"] {
        for hwnd in WinGetList("ahk_exe " exeName) {
            try {
                WinGetPos(&x, &y, &w, &h, "ahk_id " hwnd)
                title := WinGetTitle("ahk_id " hwnd)
                minMax := WinGetMinMax("ahk_id " hwnd)
                count += 1
                report .= "  hwnd=" hwnd
                    . " exe=" exeName
                    . " minMax=" minMax
                    . " rect=" x "," y "," w "," h
                    . " title=" title "`n"
            }
        }
    }
    if count = 0 {
        report .= "  none`n"
    }
    Output(report)
}

ClickImage(fileName, label, required := true) {
    global
    result := FindImage(fileName)
    if result.Found {
        CoordMode("Mouse", "Screen")
        uiRect := GetImageMatchRect(fileName, result)
        target := GetImageClickTarget(fileName, result, uiRect)
        targetX := target.X
        targetY := target.Y
        DrawUiOutline(uiRect, label)
        ClickPoint(targetX, targetY, label)
        ClearUiOutline()
        Log("clicked " label
            . " found=" result.X "," result.Y
            . " target=" targetX "," targetY)
        return true
    }
    if required {
        fallbackTarget := GetFallbackClickTarget(fileName)
        if IsObject(fallbackTarget) {
            DrawUiOutline({
                X: fallbackTarget.X - Config.FallbackTargetBoxSize // 2,
                Y: fallbackTarget.Y - Config.FallbackTargetBoxSize // 2,
                W: Config.FallbackTargetBoxSize,
                H: Config.FallbackTargetBoxSize
            }, label " fallback")
            ClickPoint(fallbackTarget.X, fallbackTarget.Y, label " fallback")
            ClearUiOutline()
            Log("clicked fallback " label " target=" fallbackTarget.X "," fallbackTarget.Y " image=" fileName)
            return true
        }
        throw Error("Image not found: " fileName)
    }
    Log("not found " fileName)
    return false
}

ClickPoint(targetX, targetY, label) {
    CoordMode("Mouse", "Screen")
    MouseGetPos(&beforeX, &beforeY)
    PreviewMousePath(targetX, targetY, label)
    MouseMove(targetX, targetY, 10)
    Sleep(120)
    ClearMousePathPreview()
    MouseGetPos(&afterMoveX, &afterMoveY)
    Click(targetX, targetY)
    Log("clicked point " label
        . " target=" targetX "," targetY
        . " mouseBefore=" beforeX "," beforeY
        . " mouseAfterMove=" afterMoveX "," afterMoveY)
}

GetImageClickOffset(fileName) {
    global
    offsetX := Config.ClickOffsetX
    offsetY := Config.ClickOffsetY
    switch fileName {
        case "wechat_search_box.png":
            offsetX += Config.SearchBoxExtraClickOffsetX
    }
    return { X: offsetX, Y: offsetY }
}

GetImageClickTarget(fileName, result, uiRect := "") {
    global
    switch fileName {
        case "wechat_search_box.png":
            return {
                X: Config.SearchX + Config.SearchBoxClickX,
                Y: Config.SearchY + Config.SearchBoxClickY
            }
        default:
            if IsObject(uiRect) {
                return {
                    X: uiRect.X + uiRect.W // 2,
                    Y: uiRect.Y + uiRect.H // 2
                }
            }
            offset := GetImageClickOffset(fileName)
            return { X: result.X + offset.X, Y: result.Y + offset.Y }
    }
}

GetImageMatchRect(fileName, result) {
    global
    path := ImageDir "\" fileName
    size := GetImageSize(path)
    return { X: result.X, Y: result.Y, W: size.W, H: size.H }
}

GetImageSize(path) {
    if !FileExist(path) {
        return { W: 24, H: 24 }
    }
    imageType := 0
    hBitmap := 0
    try hBitmap := LoadPicture(path, "GDI+ w0 h0", &imageType)
    if !hBitmap {
        return { W: 24, H: 24 }
    }
    bitmap := Buffer(A_PtrSize = 8 ? 32 : 24, 0)
    DllCall("GetObject", "Ptr", hBitmap, "Int", bitmap.Size, "Ptr", bitmap)
    width := NumGet(bitmap, 4, "Int")
    height := NumGet(bitmap, 8, "Int")
    DllCall("DeleteObject", "Ptr", hBitmap)
    if width <= 0 || height <= 0 {
        return { W: 24, H: 24 }
    }
    return { W: width, H: height }
}

GetFallbackClickTarget(fileName) {
    global
    rect := GetActionWindowRect()
    switch fileName {
        case "wechat_search_box.png":
            return {
                X: rect.X + Config.SearchBoxClickX,
                Y: rect.Y + Config.SearchBoxClickY
            }
        case "jufeng_club_entry.png":
            return {
                X: rect.X + Config.JuFengEntryFallbackClickX,
                Y: rect.Y + Config.JuFengEntryFallbackClickY
            }
        case "my_tab.png":
            return {
                X: rect.X + Config.MyTabFallbackClickX,
                Y: rect.Y + Config.MyTabFallbackClickY
            }
        default:
            return ""
    }
}

GetActionWindowRect() {
    global
    hwnd := 0
    miniHwnd := FindMiniProgramWindow()
    if miniHwnd && IsSaneActionWindow(miniHwnd) {
        hwnd := miniHwnd
    }
    try {
        activeHwnd := WinGetID("A")
        exeName := WinGetProcessName("ahk_id " activeHwnd)
        if !hwnd && IsWeChatProcess(exeName) && IsSaneActionWindow(activeHwnd) {
            hwnd := activeHwnd
        }
    }
    if !hwnd {
        hwnd := FindForegroundSizedWeChatWindow()
    }
    if !hwnd {
        hwnd := FindWeChatWindow()
    }
    if !hwnd {
        if IsSaneRect(Config.SearchX, Config.SearchY, Config.SearchW, Config.SearchH) {
            Log("action window using cached rect=" Config.SearchX "," Config.SearchY "," Config.SearchW "," Config.SearchH)
            rect := { X: Config.SearchX, Y: Config.SearchY, W: Config.SearchW, H: Config.SearchH }
            DrawWindowOutline(rect, "cached action window")
            return rect
        }
        return { X: Config.SearchX, Y: Config.SearchY, W: Config.SearchW, H: Config.SearchH }
    }
    WinGetPos(&x, &y, &w, &h, "ahk_id " hwnd)
    if !IsSaneRect(x, y, w, h) {
        Log("ignored small action window hwnd=" hwnd " rect=" x "," y "," w "," h)
        return { X: Config.SearchX, Y: Config.SearchY, W: Config.SearchW, H: Config.SearchH }
    }
    Config.SearchX := x
    Config.SearchY := y
    Config.SearchW := w
    Config.SearchH := h
    SaveActionWindowRect(x, y, w, h)
    Log("action window hwnd=" hwnd " rect=" x "," y "," w "," h)
    rect := { X: x, Y: y, W: w, H: h }
    DrawWindowOutline(rect, "action window")
    return rect
}

FindForegroundSizedWeChatWindow() {
    bestHwnd := 0
    bestScore := -1
    for exeName in ["WeChatAppEx.exe", "Weixin.exe", "Weixin2.exe", "WeChat.exe"] {
        for hwnd in WinGetList("ahk_exe " exeName) {
            if WinGetMinMax("ahk_id " hwnd) = -1 {
                continue
            }
            try {
                WinGetPos(&x, &y, &w, &h, "ahk_id " hwnd)
                if !IsSaneRect(x, y, w, h) {
                    continue
                }
                score := w * h
                if score > bestScore {
                    bestScore := score
                    bestHwnd := hwnd
                }
            }
        }
    }
    return bestHwnd
}

IsSaneActionWindow(hwnd) {
    try {
        WinGetPos(&x, &y, &w, &h, "ahk_id " hwnd)
        return IsSaneRect(x, y, w, h)
    }
    return false
}

IsSaneRect(x, y, w, h) {
    global
    if x = 0 && y = 0 && w = A_ScreenWidth && h = A_ScreenHeight {
        return false
    }
    return w >= Config.MinActionWindowW && h >= Config.MinActionWindowH
}

SaveActionWindowRect(x, y, w, h) {
    global
    if !IsSaneRect(x, y, w, h) {
        return
    }
    IniWrite(x, ActionWindowStatePath, "window", "X")
    IniWrite(y, ActionWindowStatePath, "window", "Y")
    IniWrite(w, ActionWindowStatePath, "window", "W")
    IniWrite(h, ActionWindowStatePath, "window", "H")
}

LoadLastActionWindowRect() {
    global
    if FileExist(ActionWindowStatePath) {
        x := Integer(IniRead(ActionWindowStatePath, "window", "X", Config.SearchX))
        y := Integer(IniRead(ActionWindowStatePath, "window", "Y", Config.SearchY))
        w := Integer(IniRead(ActionWindowStatePath, "window", "W", Config.SearchW))
        h := Integer(IniRead(ActionWindowStatePath, "window", "H", Config.SearchH))
    } else if !LoadActionWindowRectFromLog(&x, &y, &w, &h) {
        return false
    }
    if !IsSaneRect(x, y, w, h) {
        return false
    }
    Config.SearchX := x
    Config.SearchY := y
    Config.SearchW := w
    Config.SearchH := h
    Log("loaded cached action window rect=" x "," y "," w "," h)
    return true
}

LoadActionWindowRectFromLog(&outX, &outY, &outW, &outH) {
    global
    if !FileExist(LogFile) {
        return false
    }
    found := false
    text := FileRead(LogFile)
    for line in StrSplit(text, "`n", "`r") {
        if RegExMatch(line, "actual=(-?[0-9]+),(-?[0-9]+),([0-9]+),([0-9]+)", &m) {
            x := Integer(m[1])
            y := Integer(m[2])
            w := Integer(m[3])
            h := Integer(m[4])
            if IsSaneRect(x, y, w, h) {
                outX := x
                outY := y
                outW := w
                outH := h
                found := true
            }
        }
    }
    if found {
        SaveActionWindowRect(outX, outY, outW, outH)
    }
    return found
}

IsWeChatProcess(exeName) {
    for name in ["WeChatAppEx.exe", "Weixin.exe", "Weixin2.exe", "WeChat.exe"] {
        if exeName = name {
            return true
        }
    }
    return false
}

FindImage(fileName) {
    global
    result := { Found: false, X: 0, Y: 0 }
    path := ImageDir "\" fileName
    if !FileExist(path) {
        return result
    }
    CoordMode("Pixel", "Screen")
    region := GetImageSearchRegion(fileName)
    x1 := region.X
    y1 := region.Y
    x2 := region.X + region.W
    y2 := region.Y + region.H
    foundX := 0
    foundY := 0
    try {
        found := ImageSearch(&foundX, &foundY, x1, y1, x2, y2, "*" Config.ImageTolerance " " path)
    } catch {
        return result
    }
    if !found {
        return result
    }
    result.Found := true
    result.X := foundX
    result.Y := foundY
    return result
}

GetImageSearchRegion(fileName) {
    global
    base := {
        X: Config.SearchX,
        Y: Config.SearchY,
        W: Config.SearchW,
        H: Config.SearchH
    }
    switch fileName {
        case "wechat_search_box.png":
            return ClampRegion({
                X: Config.SearchX + Config.SearchBoxRegionX,
                Y: Config.SearchY + Config.SearchBoxRegionY,
                W: Config.SearchBoxRegionW,
                H: Config.SearchBoxRegionH
            })
        case "jufeng_club_entry.png":
            return ClampRegion({
                X: Config.SearchX + Config.LeftListRegionX,
                Y: Config.SearchY + Config.LeftListRegionY,
                W: Config.LeftListRegionW,
                H: Config.LeftListRegionH
            })
        default:
            return base
    }
}

ClampRegion(region) {
    global
    left := Max(Config.SearchX, region.X)
    top := Max(Config.SearchY, region.Y)
    right := Min(Config.SearchX + Config.SearchW, region.X + region.W)
    bottom := Min(Config.SearchY + Config.SearchH, region.Y + region.H)
    return {
        X: left,
        Y: top,
        W: Max(1, right - left),
        H: Max(1, bottom - top)
    }
}

PreviewMousePath(targetX, targetY, label) {
    global
    if !AssistMode {
        return
    }
    ClearMousePathPreview()
    OperationIndex += 1
    MouseGetPos(&startX, &startY)
    PathGui := Gui("-Caption +AlwaysOnTop +ToolWindow +E0x20", "Path Preview")
    PathGui.BackColor := "Fuchsia"
    PathGui.MarginX := 0
    PathGui.MarginY := 0
    PathGui.SetFont("s9 Bold", "Microsoft YaHei UI")
    steps := 28
    loop steps {
        if Mod(A_Index, 2) = 0 {
            continue
        }
        t := A_Index / steps
        x := Round(startX + (targetX - startX) * t)
        y := Round(startY + (targetY - startY) * t)
        dot := PathGui.AddText("x" x " y" y " w8 h8 cRed BackgroundTrans", ".")
    }
    PathGui.AddText("x" (targetX + 12) " y" (targetY - 12) " w240 h24 cRed BackgroundTrans", OperationIndex ". " label)
    PathGui.Show("x0 y0 w" A_ScreenWidth " h" A_ScreenHeight " NoActivate")
    WinSetTransColor("Fuchsia 220", PathGui)
    Sleep(Config.PathPreviewMs)
}

ClearMousePathPreview() {
    global
    if IsObject(PathGui) {
        try PathGui.Destroy()
    }
    PathGui := ""
}

DrawWindowOutline(rect, label := "") {
    global
    if !AssistMode {
        return
    }
    ClearWindowOutline()
    WindowOutlineGui := Gui("-Caption +AlwaysOnTop +ToolWindow +E0x20", "Window Outline")
    WindowOutlineGui.BackColor := "Fuchsia"
    WindowOutlineGui.MarginX := 0
    WindowOutlineGui.MarginY := 0
    WindowOutlineGui.SetFont("s9 Bold", "Microsoft YaHei UI")
    AddOutline(WindowOutlineGui, rect.X, rect.Y, rect.W, rect.H, "Red")
    if label {
        WindowOutlineGui.AddText("x" (rect.X + 8) " y" (rect.Y + 8) " w360 h24 cRed BackgroundTrans", label " " rect.X "," rect.Y "," rect.W "," rect.H)
    }
    WindowOutlineGui.Show("x0 y0 w" A_ScreenWidth " h" A_ScreenHeight " NoActivate")
    WinSetTransColor("Fuchsia 220", WindowOutlineGui)
}

ClearWindowOutline() {
    global
    if IsObject(WindowOutlineGui) {
        try WindowOutlineGui.Destroy()
    }
    WindowOutlineGui := ""
}

DrawUiOutline(rect, label := "") {
    global
    if !AssistMode {
        return
    }
    ClearUiOutline()
    UiOutlineGui := Gui("-Caption +AlwaysOnTop +ToolWindow +E0x20", "UI Outline")
    UiOutlineGui.BackColor := "Fuchsia"
    UiOutlineGui.MarginX := 0
    UiOutlineGui.MarginY := 0
    UiOutlineGui.SetFont("s9 Bold", "Microsoft YaHei UI")
    AddOutline(UiOutlineGui, rect.X, rect.Y, rect.W, rect.H, "Blue")
    centerX := rect.X + rect.W // 2
    centerY := rect.Y + rect.H // 2
    UiOutlineGui.AddText("x" (centerX - 4) " y" (centerY - 8) " w20 h20 cBlue BackgroundTrans", "+")
    if label {
        UiOutlineGui.AddText("x" (rect.X + rect.W + 8) " y" rect.Y " w320 h24 cBlue BackgroundTrans", label " center=" centerX "," centerY)
    }
    UiOutlineGui.Show("x0 y0 w" A_ScreenWidth " h" A_ScreenHeight " NoActivate")
    WinSetTransColor("Fuchsia 220", UiOutlineGui)
}

ClearUiOutline() {
    global
    if IsObject(UiOutlineGui) {
        try UiOutlineGui.Destroy()
    }
    UiOutlineGui := ""
}

AddOutline(guiObj, x, y, w, h, color) {
    thickness := 3
    guiObj.AddText("x" x " y" y " w" w " h" thickness " Background" color)
    guiObj.AddText("x" x " y" (y + h - thickness) " w" w " h" thickness " Background" color)
    guiObj.AddText("x" x " y" y " w" thickness " h" h " Background" color)
    guiObj.AddText("x" (x + w - thickness) " y" y " w" thickness " h" h " Background" color)
}

DecideSignState(capturePath := "") {
    global
    imageSigned := FindImage("today_signed.png")
    signButton := FindImage("sign_button.png")
    ocrText := capturePath ? ReadOcrText(capturePath) : ""
    normalized := StrLower(RegExReplace(ocrText, "\s+", ""))
    signedByOcr := HasAnyText(normalized, ["今日已签到", "已签到", "已签", "连续签到"])
    needsSignByOcr := HasAnyText(normalized, ["立即签到", "点击签到", "签到"])
    evidence := "image.today_signed=" (imageSigned.Found ? "FOUND" : "not_found")
        . "; image.sign_button=" (signButton.Found ? "FOUND" : "not_found")
        . "; ocr=" TrimForLog(ocrText, 160)
    if imageSigned.Found || signedByOcr {
        return { Status: "signed", Evidence: evidence }
    }
    if signButton.Found || needsSignByOcr {
        return { Status: "needs_sign", Evidence: evidence }
    }
    return { Status: "unknown", Evidence: evidence }
}

ReadOcrText(capturePath) {
    global
    if !FileExist(capturePath) {
        return ""
    }
    script := ProjectDir "\tools\ocr_windows.ps1"
    if !FileExist(script) {
        Log("OCR script missing")
        return ""
    }
    shell := ComObject("WScript.Shell")
    cmd := 'powershell -NoProfile -ExecutionPolicy Bypass -File "' script '" -ImagePath "' capturePath '"'
    try {
        exec := shell.Exec(cmd)
        text := exec.StdOut.ReadAll()
        err := exec.StdErr.ReadAll()
        if err {
            Log("OCR stderr " TrimForLog(err, 240))
        }
        Log("OCR text " TrimForLog(text, 240))
        return text
    } catch as e {
        Log("OCR failed " e.Message)
        return ""
    }
}

HasAnyText(haystack, needles) {
    for needle in needles {
        if InStr(haystack, StrLower(needle)) {
            return true
        }
    }
    return false
}

TrimForLog(text, maxLen) {
    text := StrReplace(StrReplace(text, "`r", " "), "`n", " ")
    text := Trim(text)
    if StrLen(text) > maxLen {
        return SubStr(text, 1, maxLen) "..."
    }
    return text
}

CheckAssets() {
    global
    report := "Required images:`n"
    missing := 0
    for name in RequiredImages() {
        exists := FileExist(ImageDir "\" name)
        report .= "  " name ": " (exists ? "OK" : "MISSING") "`n"
        if !exists {
            missing += 1
        }
    }
    report .= "`nOptional images:`n"
    for name in OptionalImages() {
        exists := FileExist(ImageDir "\" name)
        report .= "  " name ": " (exists ? "OK" : "missing") "`n"
    }
    Output(report)
    if CliMode {
        ExitApp(missing ? 2 : 0)
    }
    return missing = 0
}

TestImages() {
    global
    PrepareWeChat()
    CaptureScreen("before_test_images")
    report := "Image search result:`n"
    for name in RequiredImages() {
        result := FindImage(name)
        report .= "  " name ": " (result.Found ? "FOUND " result.X "," result.Y : "not found") "`n"
    }
    for name in OptionalImages() {
        if FileExist(ImageDir "\" name) {
            result := FindImage(name)
            report .= "  " name ": " (result.Found ? "FOUND " result.X "," result.Y : "not found") "`n"
        }
    }
    Output(report)
}

CaptureScreen(prefix) {
    global
    timestamp := FormatTime(, "yyyyMMdd_HHmmss")
    target := CaptureDir "\" prefix "_" timestamp ".png"
    script := ProjectDir "\tools\capture_screen.ps1"
    RunWait('powershell -NoProfile -ExecutionPolicy Bypass -File "' script '" -OutFile "' target '"', , "Hide")
    if !FileExist(target) {
        Log("warning: screenshot failed, continuing without capture.")
        return ""
    }
    Log("screenshot " target)
    return target
}

LoadConfig(path) {
    defaults := Map(
        "WeChatExe", "D:\Link\Weixin\Weixin.exe",
        "WindowX", 80,
        "WindowY", 80,
        "WindowW", 1200,
        "WindowH", 820,
        "SearchX", 0,
        "SearchY", 0,
        "SearchW", A_ScreenWidth,
        "SearchH", A_ScreenHeight,
        "ImageTolerance", 80,
        "ClickOffsetX", 8,
        "ClickOffsetY", 8,
        "SearchBoxExtraClickOffsetX", 10,
        "SearchBoxClickX", 180,
        "SearchBoxClickY", 50,
        "StartupWaitMs", 5000,
        "StepDelayMs", 1000,
        "PageLoadMs", 5000,
        "PathPreviewMs", 1200,
        "WindowSizeTolerance", 8,
        "MinActionWindowW", 320,
        "MinActionWindowH", 500,
        "FallbackTargetBoxSize", 56,
        "LoginRetryCount", 3,
        "MiniProgramTitle", "影视飓风Club",
        "SearchBoxRegionX", 55,
        "SearchBoxRegionY", 0,
        "SearchBoxRegionW", 365,
        "SearchBoxRegionH", 90,
        "LeftListRegionX", 55,
        "LeftListRegionY", 55,
        "LeftListRegionW", 365,
        "LeftListRegionH", 760,
        "JuFengEntryFallbackClickX", 132,
        "JuFengEntryFallbackClickY", 218,
        "MyTabFallbackClickX", 377,
        "MyTabFallbackClickY", 744,
        "ScrollNotches", 5,
        "SearchKeyword", "影视飓风"
    )
    if !FileExist(path) {
        for key, value in defaults {
            IniWrite(value, path, "wechat", key)
        }
    }
    obj := {}
    for key, value in defaults {
        obj.%key% := IniRead(path, "wechat", key, value)
        if Type(value) = "Integer" {
            obj.%key% := Integer(obj.%key%)
        } else if Type(value) = "Float" {
            obj.%key% := Float(obj.%key%)
        }
    }
    return obj
}

Output(text) {
    global
    Log(StrReplace(text, "`n", " | "))
    if AssistMode {
        ConsoleLog(StrReplace(text, "`n", " | "))
        return
    }
    if CliMode {
        FileAppend(text "`n", "*", "UTF-8")
    } else {
        MsgBox(text, AppTitle)
    }
}

Fail(message) {
    global
    Log("FAIL " message)
    if AssistMode {
        ConsoleLog("失败：" message)
        return
    }
    if CliMode {
        FileAppend(message "`n", "*", "UTF-8")
        ExitApp(2)
    }
    MsgBox(message, AppTitle, "Icon!")
}

Log(message) {
    global
    DirCreate(RuntimeDir)
    FileAppend(FormatTime(, "yyyy-MM-dd HH:mm:ss") " " message "`n", LogFile, "UTF-8")
}
