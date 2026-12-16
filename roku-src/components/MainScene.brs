' Cable Roku v2.1 main scene: screens, dialogs, keyboard, clock and key routing.
' Feature code lives in Profiles.brs, Guide.brs, Player.brs, OnDemand.brs, Perks.brs and Remote.brs (same scope).
sub init()
    info = CreateObject("roAppInfo")
    m.base = info.GetValue("feed_base")
    if m.base = "" then m.base = "https://chasebdillard-ai.github.io/cable/roku/v2/"
    if Right(m.base, 1) <> "/" then m.base = m.base + "/"
    m.perksUrl = info.GetValue("perks_url")
    if m.perksUrl = "" then m.perksUrl = "https://chasebdillard-ai.github.io/cable/perks.json"
    m.version = info.GetVersion()
    m.top.backgroundColor = "0x050A1FFF"
    m.top.backgroundURI = ""

    m.screens = {}
    for each s in ["profileScreen", "homeScreen", "guideScreen", "odScreen", "epScreen", "perksScreen", "playerScreen"]
        m.screens[s] = m.top.findNode(s)
    end for
    m.header = m.top.findNode("header")
    m.screenTitle = m.top.findNode("screenTitle")
    m.clock = m.top.findNode("clock")
    m.who = m.top.findNode("who")
    m.busy = m.top.findNode("busy")
    m.dialog = m.top.findNode("dialog")
    m.dialog.observeField("closed", "onDialogClosed")
    m.dlgAction = ""
    m.cur = ""
    m.favMode = false
    m.guideWant = false
    m.guideObs = false
    m.odObs = false
    m.playMode = ""
    m.playCh = invalid
    m.slateKind = ""
    m.tasks = {}

    for each id in ["profList", "homeList", "epList", "perksList"]
        styleList(m.top.findNode(id))
    end for

    m.tick = CreateObject("roSGNode", "Timer")
    m.tick.duration = 15
    m.tick.repeat = true
    m.tick.observeField("fire", "onTick")
    m.tick.control = "start"
    onTick()

    perksInit()
    startRemote()
    profilesInit()
end sub

sub styleList(l as Object)
    l.color = "0xC3CBE2FF"
    l.focusedColor = "0xFFFFFFFF"
    l.focusBitmapBlendColor = "0x3D8BFFFF"
    l.font = mkFont(34, false)
    l.focusedFont = mkFont(34, true)
end sub

function mkFont(size as Integer, bold as Boolean) as Object
    f = CreateObject("roSGNode", "Font")
    if bold then f.uri = "pkg:/fonts/nunito-bold.ttf" else f.uri = "pkg:/fonts/nunito.ttf"
    f.size = size
    return f
end function

function listContent(items as Object) as Object
    c = CreateObject("roSGNode", "ContentNode")
    for each t in items
        n = c.createChild("ContentNode")
        n.title = t
    end for
    return c
end function

' ---------- screens ----------
sub showScreen(name as String)
    for each k in m.screens
        m.screens[k].visible = (k = name)
    end for
    m.cur = name
    m.header.visible = (name <> "playerScreen")
    titles = {profileScreen: "", homeScreen: "", guideScreen: "Live Guide", odScreen: "On Demand", epScreen: "On Demand", perksScreen: "Cable Perks"}
    if titles[name] <> invalid then m.screenTitle.text = titles[name]
    if m.favMode and name = "guideScreen" then m.screenTitle.text = "Favorites"
    focusCurrent()
end sub

sub focusCurrent()
    if m.dialog.visible
        m.dialog.setFocus(true)
        return
    end if
    if m.cur = "profileScreen"
        m.top.findNode("profList").setFocus(true)
    else if m.cur = "homeScreen"
        m.top.findNode("homeList").setFocus(true)
    else if m.cur = "guideScreen"
        m.top.findNode("guideList").setFocus(true)
    else if m.cur = "odScreen"
        m.top.findNode("odGrid").setFocus(true)
    else if m.cur = "epScreen"
        m.top.findNode("epList").setFocus(true)
    else if m.cur = "perksScreen"
        m.top.findNode("perksList").setFocus(true)
    else if m.cur = "playerScreen"
        m.top.findNode("video").setFocus(true)
    end if
end sub

sub setBusy(t as String)
    m.busy.text = t
    m.busy.visible = (t <> "")
end sub

sub onTick()
    m.clock.text = cbClock(cbNowSec())
    updateWho()
    if m.cur = "guideScreen" then guideRefreshVisible()
    if m.cur = "playerScreen" then playerTick()
end sub

sub updateWho()
    parts = []
    if m.profile <> invalid then parts.push(m.profile.name)
    parts.push(perksLabel())
    m.who.text = parts.join("   " + Chr(183) + "   ")
end sub

' ---------- JSON fetch ----------
sub fetchJson(url as String, tag as String, cb as String)
    t = CreateObject("roSGNode", "FeedTask")
    t.url = url
    t.tag = tag
    t.observeField("done", cb)
    m.tasks[tag] = t
    t.control = "run"
end sub

function takeTask(ev as Object) as Object
    t = ev.getRoSGNode()
    if t <> invalid then m.tasks.Delete(t.tag)
    return t
end function

' ---------- dialogs ----------
sub showDialog(title as String, message as String, buttons as Object, action as String)
    m.dlgAction = action
    m.dialog.title = title
    m.dialog.message = message
    m.dialog.buttons = buttons
    m.dialog.visible = true
    m.dialog.setFocus(true)
end sub

sub onDialogClosed()
    m.dialog.visible = false
    a = m.dlgAction
    c = m.dialog.choice
    m.dlgAction = ""
    if a = "pair" then endPair()
    if a = "retryGuide" and c = 0
        loadGuide()
        return
    end if
    if Left(a, 6) = "player" then playerDialog(a, c)
    if Left(a, 4) = "prof" then profileDialog(a, c)
    if Left(a, 4) = "opts" then optionsDialog(a, c)
    if a = "perksClear" and c = 0 then perksClear()
    focusCurrent()
end sub

' Roku keyboard (StandardKeyboardDialog on Roku OS 10+, KeyboardDialog before that)
sub showKeyboard(title as String, message as String, initial as String, action as String)
    m.kbAction = action
    kd = CreateObject("roSGNode", "StandardKeyboardDialog")
    if kd <> invalid
        kd.title = title
        kd.message = [message]
        kd.buttons = ["OK", "Cancel"]
        kd.text = initial
        m.kbStd = true
    else
        kd = CreateObject("roSGNode", "KeyboardDialog")
        kd.title = title
        kd.message = message
        kd.buttons = ["OK", "Cancel"]
        kd.text = initial
        m.kbStd = false
    end if
    kd.observeField("buttonSelected", "onKeyboardButton")
    kd.observeField("wasClosed", "onKeyboardClosed")
    m.kb = kd
    m.top.dialog = kd
end sub

sub onKeyboardClosed()
    m.kb = invalid
    focusCurrent()
end sub

sub onKeyboardButton()
    kd = m.kb
    if kd = invalid then return
    ok = (kd.buttonSelected = 0)
    txt = kd.text
    kd.close = true
    m.kb = invalid
    a = m.kbAction
    m.kbAction = ""
    if ok and txt <> invalid then txt = txt.Trim() else txt = ""
    if not ok then txt = ""
    if a = "addProfile" then profileAddNamed(txt)
    if a = "renameProfile" then profileRenamed(txt)
    if a = "importCode" then profileImportCode(txt)
    if a = "perksCode" then perksEnter(txt)
    focusCurrent()
end sub

' ---------- home menu ----------
sub showHome()
    m.favMode = false
    l = m.top.findNode("homeList")
    m.homeItems = ["Live Guide", "Favorites", "On Demand", "Cable Perks", "Switch Profile", "Phone Remote"]
    if l.content = invalid
        l.content = listContent(m.homeItems)
        l.observeField("itemSelected", "onHomeSelected")
        l.observeField("itemFocused", "onHomeFocused")
    end if
    showScreen("homeScreen")
    if m.profile <> invalid then m.screenTitle.text = "Hi, " + m.profile.name
    onHomeFocused()
end sub

sub onHomeFocused()
    i = m.top.findNode("homeList").itemFocused
    head = ""
    body = ""
    if i = 0
        head = "Live Guide"
        body = "Every Cable channel, on now and up next. Shows start on the schedule, just like real TV." + Chr(10) + Chr(10)
        if m.prefs <> invalid and m.prefs.last <> invalid then body = body + "Last watched: channel " + cbStr(m.prefs.last) + "."
    else if i = 1
        head = "Favorites"
        n = 0
        if m.prefs <> invalid and m.prefs.fav <> invalid then n = m.prefs.fav.count()
        body = "Just your channels (" + n.toStr() + " saved). Add one from the guide or while watching: press * and pick Add to Favorites."
    else if i = 2
        head = "On Demand"
        body = "Full shows and movies, from the first episode. Pick a show, then an episode."
    else if i = 3
        head = "Cable Perks"
        body = perksLabel() + Chr(10) + Chr(10) + "Enter your Cable Perks code to unlock Members-Only channels like Movie Night on this Roku."
    else if i = 4
        head = "Switch Profile"
        body = "Change who's watching, add a profile, or import your profiles from the Cable app on your phone."
    else if i = 5
        head = "Phone Remote"
        body = "Use your phone as a remote for Cable on this Roku. You can also press * anywhere."
    end if
    m.top.findNode("homeHead").text = head
    m.top.findNode("homeBody").text = body
end sub

sub onHomeSelected()
    i = m.top.findNode("homeList").itemSelected
    if i = 0
        m.favMode = false
        openGuide()
    else if i = 1
        m.favMode = true
        openGuide()
    else if i = 2
        openOnDemand()
    else if i = 3
        openPerks()
    else if i = 4
        openProfiles()
    else if i = 5
        openPair()
    end if
end sub

' * menu: favorites, phone remote, profile
sub openOptions(ctx as String)
    ch = invalid
    if ctx = "guide" then ch = guideFocusedChannel()
    if ctx = "player" then ch = m.playCh
    m.optCh = ch
    btns = []
    if ch <> invalid
        if isFav(ch.id) then btns.push("Remove Favorite") else btns.push("Add to Favorites")
    end if
    btns.push("Phone Remote")
    btns.push("Close")
    m.optBtns = btns
    t = "Options"
    msg = "Pair your phone as a remote, or change favorites."
    if ch <> invalid
        t = cbStr(ch.n) + "  " + ch.name
        msg = "Favorites are saved for " + m.profile.name + "."
    end if
    showDialog(t, msg, btns, "opts")
end sub

sub optionsDialog(a as String, c as Integer)
    if c < 0 or c >= m.optBtns.count() then return
    b = m.optBtns[c]
    if b = "Add to Favorites" or b = "Remove Favorite"
        toggleFav(m.optCh.id)
    else if b = "Phone Remote"
        openPair()
    end if
end sub

' ---------- keys ----------
function onKeyEvent(key as String, press as Boolean) as Boolean
    if not press then return false
    if m.dialog.visible then return true
    if m.cur = "playerScreen" then return playerKey(key)
    if key = "options"
        if m.cur = "profileScreen"
            profileOptions()
        else if m.cur = "guideScreen"
            openOptions("guide")
        else
            openOptions("")
        end if
        return true
    end if
    if m.cur = "guideScreen"
        if guideKey(key) then return true
    end if
    if key = "back"
        if m.cur = "guideScreen" or m.cur = "odScreen" or m.cur = "perksScreen"
            showHome()
            return true
        end if
        if m.cur = "epScreen"
            showScreen("odScreen")
            return true
        end if
        if m.cur = "profileScreen" and m.profile <> invalid
            showHome()
            return true
        end if
        return false ' home / first profile picker: leave the channel
    end if
    return false
end function
