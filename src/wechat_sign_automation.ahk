#Requires AutoHotkey v2.0
#SingleInstance Force

global AppTitle := "Advanced Auto Sign"
global ProjectDir := RegExReplace(A_ScriptDir, "\\src$")
global ImageDir := ProjectDir "\assets\images"
global RuntimeDir := ProjectDir "\runtime"
global CaptureDir := RuntimeDir "\captures"
global LogFile := RuntimeDir "\automation.log"
global ConfigPath := ProjectDir "\wechat_sign_config.ini"
global CliMode := A_Args.Length > 0
global Config := ""

Main()

Main() {
    global
    DirCreate(RuntimeDir)
    DirCreate(CaptureDir)
    DirCreate(ImageDir)
    Config := LoadConfig(ConfigPath)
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
            case "run":
                RunFlow()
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
    appGui.AddButton("x+10 w200 h32", "Open Images").OnEvent("Click", (*) => Run(ImageDir))
    appGui.Show()
}

PrintHelp() {
    text := "Commands:`n"
        . "  prepare`n"
        . "  screenshot`n"
        . "  check-assets`n"
        . "  test-images`n"
        . "  run"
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

RunFlow() {
    global
    try {
        PrepareWeChat()
        CaptureScreen("before_run")

        if ClickImage("wechat_search_box.png", "WeChat search box", true) {
            Sleep(300)
            Send("^a")
            SendText(Config.SearchKeyword)
            Sleep(Config.StepDelayMs)
        }

        if ClickImage("jufeng_club_entry.png", "JuFeng Club entry", true) {
            Sleep(Config.PageLoadMs)
            CaptureScreen("after_open_mini_program")
        }

        if ClickImage("new_user_popup_close.png", "new user popup close", false) {
            Sleep(Config.StepDelayMs)
        } else if ClickImage("new_user_popup_claim.png", "new user popup claim", false) {
            Sleep(Config.StepDelayMs)
        }

        ClickImage("my_tab.png", "My tab", true)
        Sleep(Config.StepDelayMs)
        Send("{WheelDown " Config.ScrollNotches "}")
        Sleep(Config.StepDelayMs)

        ClickImage("calendar_sign_entry.png", "calendar sign entry", true)
        Sleep(Config.PageLoadMs)
        CaptureScreen("after_open_sign_page")

        if FindImage("today_signed.png").Found {
            Output("Already signed today.")
            return
        }

        if ClickImage("sign_button.png", "sign button", false) {
            Sleep(Config.PageLoadMs)
            CaptureScreen("after_sign_click")
            Output("Clicked sign button.")
            return
        }

        Fail("Sign page opened, but neither today_signed.png nor sign_button.png was found.")
    } catch as err {
        Fail(err.Message)
    }
}

PrepareWeChat() {
    global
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

    WinActivate("ahk_id " hwnd)
    if !WinWaitActive("ahk_id " hwnd, , 5) {
        Fail("Could not activate WeChat window.")
        return false
    }
    WinRestore("ahk_id " hwnd)
    WinMove(Config.WindowX, Config.WindowY, Config.WindowW, Config.WindowH, "ahk_id " hwnd)
    Sleep(500)
    Log("prepared hwnd=" hwnd)
    return hwnd
}

FindWeChatWindow() {
    for exeName in ["Weixin.exe", "Weixin2.exe", "WeChat.exe"] {
        for hwnd in WinGetList("ahk_exe " exeName) {
            if WinGetMinMax("ahk_id " hwnd) != -1 {
                return hwnd
            }
        }
    }
    return 0
}

ClickImage(fileName, label, required := true) {
    global
    result := FindImage(fileName)
    if result.Found {
        CoordMode("Mouse", "Screen")
        MouseMove(result.X + Config.ClickOffsetX, result.Y + Config.ClickOffsetY, 10)
        Click()
        Log("clicked " label " at " result.X "," result.Y)
        return true
    }
    if required {
        Fail("Image not found: " fileName)
    }
    Log("not found " fileName)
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
    x1 := Config.SearchX
    y1 := Config.SearchY
    x2 := Config.SearchX + Config.SearchW
    y2 := Config.SearchY + Config.SearchH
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
        Fail("Screenshot failed.")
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
        "StartupWaitMs", 5000,
        "StepDelayMs", 1000,
        "PageLoadMs", 5000,
        "ScrollNotches", 5,
        "SearchKeyword", "ying shi ju feng"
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
        }
    }
    return obj
}

Output(text) {
    global
    Log(StrReplace(text, "`n", " | "))
    if CliMode {
        FileAppend(text "`n", "*", "UTF-8")
    } else {
        MsgBox(text, AppTitle)
    }
}

Fail(message) {
    global
    Log("FAIL " message)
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
