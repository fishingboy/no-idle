#Requires AutoHotkey v2.0
#SingleInstance Force
Persistent
InstallKeybdHook
InstallMouseHook

; ===== 設定 =====
IntervalMinMinutes := 10          ; 最短間隔（分鐘）
IntervalMaxMinutes := 14          ; 最長間隔（分鐘），請保持在 18 以下
RobloxWindow := "ahk_exe RobloxPlayerBeta.exe"
BusyWaitSeconds := 120            ; 使用者正在操作電腦時，最多等待幾秒
; ================

Enabled := true
NextRunText := ""
BusyWaited := 0

A_TrayMenu.Delete()
A_TrayMenu.Add("立即觸發一次", (*) => Nudge(true))
A_TrayMenu.Add("暫停", TogglePause)
A_TrayMenu.Add()
A_TrayMenu.Add("結束", (*) => ExitApp())

^!p:: TogglePause()
^!n:: Nudge(true)

ScheduleNext()

ScheduleNext() {
    global NextRunText, BusyWaited
    BusyWaited := 0
    delay := Random(IntervalMinMinutes * 60000, IntervalMaxMinutes * 60000)
    NextRunText := FormatTime(DateAdd(A_Now, delay // 1000, "Seconds"), "HH:mm:ss")
    SetTimer(TimerTick, -delay)
    UpdateTip()
}

TimerTick() {
    Nudge(false)
}

UpdateTip() {
    A_IconTip := Enabled ? "no-idle：執行中`n下一次觸發 " NextRunText : "no-idle：已暫停"
}

TogglePause(*) {
    global Enabled
    Enabled := !Enabled
    A_TrayMenu.Rename(Enabled ? "繼續" : "暫停", Enabled ? "暫停" : "繼續")
    if Enabled
        ScheduleNext()
    else {
        SetTimer(TimerTick, 0)
        UpdateTip()
    }
}

; manual = true 表示由熱鍵或選單觸發：不檢查暫停狀態，也不重新排程
Nudge(manual) {
    global BusyWaited
    if !manual && !Enabled
        return

    hwnd := WinExist(RobloxWindow)
    if !hwnd {
        if manual
            TrayTip("找不到 Roblox 視窗", "no-idle")
        else
            ScheduleNext()
        return
    }

    if !manual {
        ; 使用者正在玩 Roblox：不需要動作
        if WinActive("ahk_id " hwnd) && A_TimeIdlePhysical < 60000 {
            ScheduleNext()
            return
        }
        ; 使用者正在用其他程式：等停手 3 秒再動作，避免按鍵打錯視窗
        if A_TimeIdlePhysical < 3000 && BusyWaited < BusyWaitSeconds {
            BusyWaited += 5
            SetTimer(TimerTick, -5000)
            return
        }
    }

    sent := false
    try {
        prev := WinExist("A")
        wasMinimized := WinGetMinMax("ahk_id " hwnd) = -1
        if wasMinimized
            WinRestore("ahk_id " hwnd)
        WinActivate("ahk_id " hwnd)
        if WinWaitActive("ahk_id " hwnd, , 2) {
            Sleep(200)
            TapKey("Left")
            Sleep(150)
            TapKey("Right")
            Sleep(200)
            sent := true
        }
        if wasMinimized
            WinMinimize("ahk_id " hwnd)
        if prev && prev != hwnd && WinExist("ahk_id " prev)
            WinActivate("ahk_id " prev)
    } catch as err {
        TrayTip("觸發失敗：" err.Message, "no-idle")
    }

    if manual {
        if !sent
            TrayTip("無法切換到 Roblox 視窗", "no-idle")
        return
    }
    ; 沒送成功就不等下一輪，30 秒後重試，避免超過 20 分鐘期限
    if sent
        ScheduleNext()
    else
        RetrySoon()
}

RetrySoon() {
    global NextRunText
    NextRunText := FormatTime(DateAdd(A_Now, 30, "Seconds"), "HH:mm:ss") "（重試）"
    SetTimer(TimerTick, -30000)
    UpdateTip()
}

; 遊戲通常需要按住一小段時間才會認到按鍵
TapKey(key) {
    SendEvent("{" key " down}")
    Sleep(80)
    SendEvent("{" key " up}")
}
