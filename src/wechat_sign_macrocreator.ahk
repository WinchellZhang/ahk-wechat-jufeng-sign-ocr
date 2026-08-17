; Require AutoHotkey v1, which is the syntax style Pulover's Macro Creator usually exports.
#Requires AutoHotkey v1.1

; Keep only one copy of this automation script running at a time.
#SingleInstance Force

; Keep coordinate and image matching positions relative to the full screen.
CoordMode, Mouse, Screen
CoordMode, Pixel, Screen

; Create a global flag that becomes true when you press F8.
ContinueRequested := 0

; Create a global flag that becomes true when you press Esc.
AbortRequested := 0

; Register F8 as the key used to continue to the next step.
Hotkey, F8, ContinueHotkey

; Register Esc as the key used to stop the assisted flow.
Hotkey, Esc, AbortHotkey

; Set the working directory to the folder that contains this script.
SetWorkingDir, %A_ScriptDir%

; Store the project root folder, which is one level above the src folder.
ProjectDir := RegExReplace(A_ScriptDir, "\\src$")

; Store the folder that contains the small screenshots used by ImageSearch.
ImageDir := ProjectDir . "\assets\images"

; Store the local configuration file path.
ConfigPath := ProjectDir . "\wechat_sign_config.ini"

; Read the WeChat executable path from the config file.
IniRead, WeChatExe, %ConfigPath%, wechat, WeChatExe, D:\Link\Weixin\Weixin.exe

; Read the target WeChat window position from the config file.
IniRead, WindowX, %ConfigPath%, wechat, WindowX, 80

; Read the target WeChat window top position from the config file.
IniRead, WindowY, %ConfigPath%, wechat, WindowY, 80

; Read the target WeChat window width from the config file.
IniRead, WindowW, %ConfigPath%, wechat, WindowW, 1200

; Read the target WeChat window height from the config file.
IniRead, WindowH, %ConfigPath%, wechat, WindowH, 820

; Read the allowed image matching tolerance from the config file.
IniRead, ImageTolerance, %ConfigPath%, wechat, ImageTolerance, 80

; Read the delay used between normal UI actions.
IniRead, StepDelayMs, %ConfigPath%, wechat, StepDelayMs, 1000

; Read the delay used after opening or switching pages.
IniRead, PageLoadMs, %ConfigPath%, wechat, PageLoadMs, 5000

; Read how many wheel notches should be used to scroll down.
IniRead, ScrollNotches, %ConfigPath%, wechat, ScrollNotches, 5

; Read the keyword typed into WeChat search.
IniRead, SearchKeyword, %ConfigPath%, wechat, SearchKeyword, ying shi ju feng

; Use the prepared WeChat window rectangle as the image search area.
SearchX := WindowX
SearchY := WindowY
SearchW := WindowW
SearchH := WindowH

; Allow a syntax/startup smoke test without touching WeChat.
if (A_Args.Length() > 0 && A_Args[1] = "--self-test")
{
    FileAppend, OK`n, *
    ExitApp
}

; Start the complete sign-in automation flow.
Gosub, RunWechatSignFlow

; Exit the script after the automation flow finishes.
ExitApp

; This label contains the main WeChat sign-in process.
RunWechatSignFlow:

; Tell the user that the next step will prepare the WeChat window.
StepMessage := "Next: activate desktop WeChat and move it to a fixed window position.`n`nCheck that WeChat can open normally, then press F8."
Gosub, WaitForNextStep

; Bring WeChat to the front and resize it to a predictable position.
Gosub, PrepareWeChat

; Tell the user that the next step will click the WeChat search box.
StepMessage := "Next: click the WeChat search box by image matching.`n`nCheck that the main WeChat window is visible, then press F8."
Gosub, WaitForNextStep

; Click the WeChat search box by matching its screenshot.
ImageName := "wechat_search_box.png"
Gosub, ClickRequiredImage

; Tell the user that the next step will type the search keyword.
StepMessage := "Next: clear the search box and type keyword: " . SearchKeyword . "`n`nCheck that the search box has focus, then press F8."
Gosub, WaitForNextStep

; Wait briefly before typing into the search box.
Sleep, 300

; Select any existing text in the search box.
Send, ^a

; Type the configured search keyword.
SendInput, %SearchKeyword%

; Wait for WeChat search results to update.
Sleep, %StepDelayMs%

; Tell the user that the next step will open the mini program search result.
StepMessage := "Next: click the JuFeng Club mini program entry by image matching.`n`nCheck that the search result is visible, then press F8."
Gosub, WaitForNextStep

; Click the mini program entry in the search results.
ImageName := "jufeng_club_entry.png"
Gosub, ClickRequiredImage

; Wait for the mini program to load.
Sleep, %PageLoadMs%

; Tell the user that the next step will handle a possible new-user popup.
StepMessage := "Next: handle the new-user popup if it appears. If no popup appears, this step is skipped.`n`nCheck that the mini program has loaded, then press F8."
Gosub, WaitForNextStep

; Try to close the new-user popup if it appears.
ImageName := "new_user_popup_close.png"
Gosub, ClickOptionalImage

; Try to claim the new-user popup reward if that version appears instead.
ImageName := "new_user_popup_claim.png"
Gosub, ClickOptionalImage

; Tell the user that the next step will click the My tab.
StepMessage := "Next: click the bottom My tab.`n`nCheck that any popup has been handled, then press F8."
Gosub, WaitForNextStep

; Click the bottom "My" tab inside the mini program.
ImageName := "my_tab.png"
Gosub, ClickRequiredImage

; Wait for the personal page to settle.
Sleep, %StepDelayMs%

; Tell the user that the next step will scroll down.
StepMessage := "Next: scroll down to look for the calendar sign-in entry.`n`nCheck that you are on the My page, then press F8."
Gosub, WaitForNextStep

; Scroll down to the area that contains the calendar sign-in entry.
Send, {WheelDown %ScrollNotches%}

; Wait for the scrolled page to settle.
Sleep, %StepDelayMs%

; Tell the user that the next step will click the calendar sign-in entry.
StepMessage := "Next: click the calendar sign-in entry by image matching.`n`nCheck that the entry is visible on screen, then press F8."
Gosub, WaitForNextStep

; Click the calendar sign-in entry.
ImageName := "calendar_sign_entry.png"
Gosub, ClickRequiredImage

; Wait for the sign-in page to load.
Sleep, %PageLoadMs%

; Tell the user that the next step will only check whether today is already signed.
StepMessage := "Next: only check whether the today-signed image is visible.`n`nThis step will not click a sign-in button. Check that the page has loaded, then press F8."
Gosub, WaitForNextStep

; Check whether the page already shows that today's sign-in is done.
ImageName := "today_signed.png"
Gosub, FindImageOnly

; Stop successfully if the already-signed image is visible.
if (ImageFound = 1)
{
    MsgBox, 64, WeChat Sign, Today is already signed.
    Return
}

; Tell the user that the script reached the end of the image-backed flow.
MsgBox, 64, WeChat Sign, Finished the current flow covered by existing image assets.`n`nIf the page is not signed yet, capture sign_button.png before continuing.

; Return from the main flow label.
Return

; This label prepares the WeChat window.
PrepareWeChat:

; Try to activate WeChat by its common process names.
WinActivate, ahk_exe Weixin.exe

; Give WeChat a short moment to become active.
WinWaitActive, ahk_exe Weixin.exe,, 2

; Remember the active WeChat window selector when this process name works.
WechatWindow := "ahk_exe Weixin.exe"

; If WeChat did not activate, try another common process name.
if ErrorLevel
{
    WinActivate, ahk_exe Weixin2.exe
    WinWaitActive, ahk_exe Weixin2.exe,, 2
    WechatWindow := "ahk_exe Weixin2.exe"
}

; If WeChat still did not activate, try the English process name.
if ErrorLevel
{
    WinActivate, ahk_exe WeChat.exe
    WinWaitActive, ahk_exe WeChat.exe,, 2
    WechatWindow := "ahk_exe WeChat.exe"
}

; If no WeChat window was found, start WeChat from the configured executable path.
if ErrorLevel
{
    Run, %WeChatExe%
    Sleep, 5000

    ; Try the normal WeChat process name again after launching it.
    WinActivate, ahk_exe Weixin.exe
    WinWaitActive, ahk_exe Weixin.exe,, 2
    WechatWindow := "ahk_exe Weixin.exe"

    ; Try the alternate WeChat process name again after launching it.
    if ErrorLevel
    {
        WinActivate, ahk_exe Weixin2.exe
        WinWaitActive, ahk_exe Weixin2.exe,, 2
        WechatWindow := "ahk_exe Weixin2.exe"
    }

    ; Try the English WeChat process name again after launching it.
    if ErrorLevel
    {
        WinActivate, ahk_exe WeChat.exe
        WinWaitActive, ahk_exe WeChat.exe,, 2
        WechatWindow := "ahk_exe WeChat.exe"
    }

    ; Stop the script if WeChat still cannot be activated after launching.
    if ErrorLevel
    {
        MsgBox, 16, WeChat Sign, Could not activate WeChat after launching it.
        ExitApp
    }
}

; Activate the WeChat window that was found most recently.
WinActivate, %WechatWindow%

; Restore the active window in case it is minimized or maximized.
WinRestore, %WechatWindow%

; Move WeChat to a fixed rectangle so screenshots match more reliably.
WinMove, %WechatWindow%,, %WindowX%, %WindowY%, %WindowW%, %WindowH%

; Wait briefly after resizing the window.
Sleep, 500

; Return to the caller.
Return

; This label shows a non-blocking prompt and waits until you press F8.
WaitForNextStep:

; Reset the continue flag before showing the next-step prompt.
ContinueRequested := 0

; Show a small always-on-top progress window as the assisted prompt box.
Progress, B1 FS10 W560 H130 ZH0, %StepMessage%`n`nHotkeys: F8 = continue, Esc = abort., WeChat Sign Assist, WeChat Sign Assist

; Wait until F8 or Esc changes one of the control flags.
while (ContinueRequested = 0)
{
    Sleep, 80
}

; Hide the prompt window after a key is pressed.
Progress, Off

; Stop the script when Esc was pressed.
if (AbortRequested = 1)
{
    MsgBox, 48, WeChat Sign, Assisted flow aborted.
    ExitApp
}

; Return to the caller.
Return

; This label finds an image and clicks it, failing if the image is missing.
ClickRequiredImage:

; Search for the requested image in the configured WeChat window area.
Gosub, FindImageOnly

; Stop the script if a required image cannot be found.
if (ImageFound != 1)
{
    MsgBox, 16, WeChat Sign, Required image not found: %ImageName%
    ExitApp
}

; Move the mouse to the matched image position with a small inside offset.
MouseMove, % FoundX + 8, % FoundY + 8, 10

; Click the matched image.
Click

; Wait after the click.
Sleep, %StepDelayMs%

; Return to the caller.
Return

; This hotkey label lets the assisted flow continue.
ContinueHotkey:

; Mark the current assisted step as approved by the user.
ContinueRequested := 1

; Return from the hotkey label.
Return

; This hotkey label stops the assisted flow.
AbortHotkey:

; Mark the assisted flow as aborted by the user.
AbortRequested := 1

; Let the waiting loop continue so it can exit cleanly.
ContinueRequested := 1

; Return from the hotkey label.
Return

; This label finds an image and clicks it only when it is visible.
ClickOptionalImage:

; Search for the optional image in the configured WeChat window area.
Gosub, FindImageOnly

; Click the optional image only when it was found.
if (ImageFound = 1)
{
    MouseMove, % FoundX + 8, % FoundY + 8, 10
    Click
    Sleep, %StepDelayMs%
}

; Return to the caller even when the optional image is missing.
Return

; This label searches for ImageName and stores the result in ImageFound, FoundX, and FoundY.
FindImageOnly:

; Build the full path to the image asset.
ImagePath := ImageDir . "\" . ImageName

; Assume the image is not found until ImageSearch proves otherwise.
ImageFound := 0

; Stop searching immediately if the image file does not exist.
if !FileExist(ImagePath)
{
    Return
}

; Calculate the bottom-right corner of the image search area.
SearchRight := SearchX + SearchW
SearchBottom := SearchY + SearchH

; Search the screen area for the screenshot image with configured tolerance.
ImageSearch, FoundX, FoundY, %SearchX%, %SearchY%, %SearchRight%, %SearchBottom%, *%ImageTolerance% %ImagePath%

; Mark the image as found when ImageSearch succeeds.
if (ErrorLevel = 0)
{
    ImageFound := 1
}

; Return to the caller.
Return
