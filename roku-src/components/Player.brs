' ---------- Player: live channels on the schedule, On Demand episodes, retry dialog, YouTube hand-off ----------
' Live rule: an ov covering now plays at now-start+so; otherwise the loop item at n-st+so; between items an
' "Up next" slate holds until the next start. The only reloads are at a program boundary or after a failure.
sub playerSetup()
    if m.video <> invalid then return
    m.video = m.top.findNode("video")
    m.video.observeField("state", "onVideoState")
    m.slate = m.top.findNode("slate")
    m.infoBar = m.top.findNode("infoBar")
    m.bTimer = CreateObject("roSGNode", "Timer")
    m.bTimer.observeField("fire", "onBoundary")
    m.stall = CreateObject("roSGNode", "Timer")
    m.stall.duration = 30
    m.stall.observeField("fire", "onStall")
    m.ibTimer = CreateObject("roSGNode", "Timer")
    m.ibTimer.duration = 6
    m.ibTimer.observeField("fire", "hideInfo")
    m.retries = 0
    m.hlsIdx = 0
    m.slateKind = ""
    m.waitFeed = ""
end sub

' ---------- live ----------
sub tune(ch as Object)
    playerSetup()
    stopVideo()
    m.playMode = "live"
    m.playCh = ch
    m.playJ = invalid
    m.playR = invalid
    m.retries = 0
    m.hlsIdx = 0
    setLastChannel(ch.n)
    setBug(ch)
    remoteInfo(cbStr(ch.n) + " " + ch.name)
    showScreen("playerScreen")
    if ch.lock and not perksOn()
        slate("lock", "MEMBERS ONLY", ch.name, "This channel is for Cable Perks members. Enter your code in Cable Perks from the main menu." + Chr(10) + "Up/Down: other channels    Back: guide")
        showInfo()
        return
    end if
    j = cacheGet(ch.id)
    if j <> invalid
        m.playJ = j
        playNow()
    else
        slate("tuning", cbStr(ch.n) + "  " + ch.name, "Tuning in...", "")
        m.waitFeed = ch.id
        chLoad(ch.id, true)
    end if
    showInfo()
end sub

' called by Guide.brs whenever a ch/<id>.json fetch finishes
sub playerOnFeed(id as String, er as String, j as Dynamic)
    if m.playMode <> "live" or m.playCh = invalid or m.playCh.id <> id then return
    if j <> invalid
        m.playJ = j ' a background refresh only swaps the data; the picture is not reloaded
        if m.waitFeed = id
            m.waitFeed = ""
            playNow()
        end if
    else if m.waitFeed = id
        m.waitFeed = ""
        playFailed("Couldn't load this channel's schedule (" + er + ").")
    end if
end sub

sub playNow()
    if m.playJ = invalid then return
    now = cbNowSec()
    r = cbWhatsOn(m.playJ, now)
    m.playR = r
    armBoundary(r.endAt - now)
    if r.mode = "play"
        if r.kind = "mp4" or r.kind = "hls"
            playVideo(r.src, r.kind, r.off, false, r.title)
        else if r.kind = "yt" or r.kind = "ytlive"
            stopVideo()
            slate("yt", "ON YOUTUBE  " + Chr(183) + "  " + cbStr(m.playCh.n) + " " + m.playCh.name, r.title, "This program plays in the YouTube app. Press OK to watch it there (Cable closes)." + Chr(10) + "Up/Down: other channels    Back: guide")
        else
            upNext(r)
        end if
    else if r.mode = "live"
        urls = m.playJ.hls
        if m.hlsIdx >= urls.count() then m.hlsIdx = 0
        playVideo(cbStr(urls[m.hlsIdx]), "hls", 0, true, m.playCh.name)
    else if r.mode = "slate"
        upNext(r)
    else
        stopVideo()
        slate("off", cbStr(m.playCh.n) + "  " + m.playCh.name, "Nothing scheduled right now", "Check back soon.    Up/Down: other channels")
    end if
    updateInfo()
end sub

sub upNext(r as Object)
    stopVideo()
    t = "Off air"
    s = ""
    if r.nextTitle <> ""
        t = "Up next: " + r.nextTitle
        s = "at " + cbClock(r.nextAt)
    end if
    slate("next", cbStr(m.playCh.n) + "  " + m.playCh.name, t, s)
end sub

sub armBoundary(sec as Double)
    m.bTimer.control = "stop"
    if sec < 1 then sec = 1
    if sec > 86400 then sec = 86400
    m.bTimer.duration = sec + 0.5
    m.bTimer.control = "start"
end sub

sub onBoundary()
    if m.cur <> "playerScreen" or m.playMode <> "live" then return
    m.retries = 0
    playNow()
    if m.playCh <> invalid then chLoad(m.playCh.id, true) ' freshen the schedule for the next boundary
    showInfo()
end sub

sub flip(d as Integer)
    lst = m.channels
    if m.favMode and m.gList <> invalid and m.gList.count() > 0 then lst = m.gList
    if lst = invalid or lst.count() = 0 or m.playCh = invalid then return
    i = 0
    for k = 0 to lst.count() - 1
        if lst[k].id = m.playCh.id then i = k
    end for
    i = i + d
    if i < 0 then i = lst.count() - 1
    if i >= lst.count() then i = 0
    tune(lst[i])
end sub

' ---------- video ----------
sub playVideo(url as String, fmt as String, off as Double, live as Boolean, title as String)
    c = CreateObject("roSGNode", "ContentNode")
    c.url = url
    c.streamFormat = fmt
    c.title = title
    c.live = live
    if off > 1 and not live then c.playStart = Int(off)
    m.video.setCertificatesFile("common:/certs/ca-bundle.crt")
    m.video.initClientCertificates()
    m.video.content = c
    m.video.control = "play"
    m.slate.visible = false
    m.slateKind = ""
    m.video.setFocus(true)
end sub

sub stopVideo()
    if m.video = invalid then return
    m.stall.control = "stop"
    m.video.control = "stop"
end sub

sub onVideoState()
    st = m.video.state
    if st = "playing"
        m.stall.control = "stop"
        m.slate.visible = false
        setBusy("")
    else if st = "buffering"
        m.stall.control = "stop"
        m.stall.control = "start"
    else if st = "error"
        m.stall.control = "stop"
        er = m.video.errorMsg
        if er = invalid then er = ""
        playFailed(er)
    else if st = "finished"
        m.stall.control = "stop"
        if m.playMode = "od"
            odNext(true)
        else if m.playR <> invalid and m.playR.endAt - cbNowSec() > 5
            upNext({nextTitle: m.playR.nextTitle, nextAt: m.playR.nextAt}) ' file ran short: wait for the slot to end
        else
            playNow()
        end if
    end if
end sub

sub onStall()
    if m.video.state = "buffering" then playFailed("The stream stalled.")
end sub

' a failure retries the same program up to 3 times, then asks. It never skips on its own.
sub playFailed(why as String)
    if m.cur <> "playerScreen" then return
    m.lastErr = why
    if m.playMode = "od" and m.video.position > 5 then m.odResume = m.video.position
    m.retries = m.retries + 1
    if m.retries <= 3
        setBusy("Reconnecting (" + m.retries.toStr() + " of 3)...")
        m.retryTimer = CreateObject("roSGNode", "Timer")
        m.retryTimer.duration = 2 * m.retries
        m.retryTimer.observeField("fire", "retryNow")
        m.retryTimer.control = "start"
        return
    end if
    setBusy("")
    stopVideo()
    nxt = "Next channel"
    if m.playMode = "od" then nxt = "Next program"
    msg = "This program isn't playing right now."
    if why <> "" then msg = msg + " (" + why + ")"
    msg = msg + Chr(10) + Chr(10) + "You can keep waiting while Cable tries again, move on, or go back."
    showDialog("Technical difficulties", msg, ["Keep waiting", nxt, "Back"], "playerFail")
end sub

sub retryNow()
    if m.cur <> "playerScreen" then return
    if m.playMode = "od"
        odPlayCurrent(m.odResume)
        return
    end if
    if m.playJ = invalid
        m.waitFeed = m.playCh.id
        chLoad(m.playCh.id, true)
        return
    end if
    if m.playR <> invalid and m.playR.mode = "live" then m.hlsIdx = m.hlsIdx + 1 ' live channels rotate through their backup urls
    playNow()
end sub

sub playerDialog(a as String, c as Integer)
    if a <> "playerFail" then return
    if c = 0
        m.retries = 0
        slate("wait", "PLEASE STAND BY", "Trying again...", "")
        retryNow()
    else if c = 1
        if m.playMode = "od" then odNext(false) else flip(1)
    else
        playerBack()
    end if
end sub

sub playerBack()
    stopVideo()
    if m.bTimer <> invalid then m.bTimer.control = "stop"
    hideInfo()
    setBusy("")
    remoteInfo("Cable on Roku")
    if m.playMode = "od"
        showScreen("epScreen")
        m.top.findNode("epList").jumpToItem = m.odIdx
    else
        idx = -1
        if m.playCh <> invalid then idx = guideIndexOf(m.playCh.id)
        if idx >= 0 and m.top.findNode("guideList").content <> invalid
            m.top.findNode("guideList").jumpToItem = idx
            showScreen("guideScreen")
            guideEnsure(idx)
            guideRefreshVisible()
        else
            openGuide()
        end if
    end if
end sub

' ---------- slates and info bar ----------
sub slate(kind as String, kicker as String, title as String, sub1 as String)
    m.slateKind = kind
    m.top.findNode("slateKicker").text = kicker
    m.top.findNode("slateTitle").text = title
    m.top.findNode("slateSub").text = sub1
    m.slate.visible = true
    m.video.setFocus(true)
end sub

sub showInfo()
    updateInfo()
    m.infoBar.visible = true
    m.ibTimer.control = "stop"
    m.ibTimer.control = "start"
end sub

sub hideInfo()
    if m.infoBar <> invalid then m.infoBar.visible = false
end sub

sub updateInfo()
    if m.infoBar = invalid then return
    now = cbNowSec()
    prog = 0
    if m.playMode = "od"
        ep = m.odEps[m.odIdx]
        m.top.findNode("ibNum").text = ""
        m.top.findNode("ibLogo").uri = ""
        m.top.findNode("ibTitle").text = cbStr(ep[2])
        m.top.findNode("ibSub").text = m.odShow + "   " + Chr(183) + "   Episode " + (m.odIdx + 1).toStr() + " of " + m.odEps.count().toStr()
        m.top.findNode("ibNext").text = ""
        if m.odIdx + 1 < m.odEps.count() then m.top.findNode("ibNext").text = "Next: " + cbStr(m.odEps[m.odIdx + 1][2])
        d = cbNum(ep[3])
        if d > 0 and m.video.position > 0 then prog = m.video.position / d
    else if m.playCh <> invalid
        m.top.findNode("ibNum").text = cbStr(m.playCh.n)
        m.top.findNode("ibLogo").uri = m.playCh.logo
        r = m.playR
        ttl = m.playCh.name
        sb = ""
        nx = ""
        if m.playCh.lock and not perksOn()
            sb = "Members only"
        else if r <> invalid
            if r.mode = "play"
                ttl = r.title
                sb = m.playCh.name + "   " + Chr(183) + "   ends " + cbClock(r.endAt) + "   " + Chr(183) + "   " + cbDur(r.endAt - now) + " left"
                tot = r.off + (r.endAt - (now - 0))
                if r.endAt > now and tot > 0 then prog = (tot - (r.endAt - now)) / tot
            else if r.mode = "live"
                ttl = m.playCh.name
                sb = "Live"
                prog = 1
            else
                sb = m.playCh.name + "   " + Chr(183) + "   off air"
            end if
            if r.nextTitle <> "" and r.nextAt > 0 then nx = "Next: " + r.nextTitle + "  at " + cbClock(r.nextAt)
        else
            sb = "Tuning in..."
        end if
        m.top.findNode("ibTitle").text = ttl
        m.top.findNode("ibSub").text = sb
        m.top.findNode("ibNext").text = nx
    end if
    if prog < 0 then prog = 0
    if prog > 1 then prog = 1
    m.top.findNode("ibProg").width = Int(1374 * prog)
end sub

sub playerTick()
    if m.infoBar <> invalid and m.infoBar.visible then updateInfo()
end sub

function playerKey(key as String) as Boolean
    if key = "back"
        playerBack()
    else if key = "up" or key = "channelUp"
        if m.playMode = "live" then flip(1)
    else if key = "down" or key = "channelDown"
        if m.playMode = "live" then flip(-1)
    else if key = "OK"
        if m.slateKind = "yt" and m.playR <> invalid
            launchYouTube(m.playR.src)
        else
            showInfo()
        end if
    else if key = "options"
        if m.playMode = "live" then openOptions("player") else openOptions("")
    else if key = "info" or key = "left" or key = "right"
        showInfo()
    end if
    return true
end function

' ---------- YouTube hand-off (ECP launch 837, from v1.1) ----------
sub launchYouTube(videoId as String)
    if m.launchTask <> invalid then return
    setBusy("Opening YouTube...")
    t = CreateObject("roSGNode", "LaunchTask")
    t.videoId = videoId
    t.observeField("done", "onLaunchDone")
    m.launchTask = t
    t.control = "run"
end sub

sub onLaunchDone()
    t = m.launchTask
    m.launchTask = invalid
    setBusy("")
    if t = invalid then return
    if t.status = "ok" then return
    if t.status = "no_youtube"
        showDialog("YouTube channel needed", "This program plays in the official YouTube channel. Add YouTube from the Roku Channel Store (Streaming Channels > Search > YouTube), then try again.", ["OK"], "")
    else if t.status = "blocked"
        showDialog("Allow Cable to open YouTube", "Cable opens YouTube over the Roku's local control port, which is turned off. Go to Settings > System > Advanced system settings > Control by mobile apps and set Network access to Default or Permissive. (Error " + t.detail + ")", ["OK"], "")
    else
        showDialog("Couldn't open YouTube", "Cable couldn't start the YouTube channel (" + t.detail + "). Make sure YouTube is installed and Control by mobile apps is enabled.", ["OK"], "")
    end if
end sub

' see-through corner bug (web #bug: white logo, 42% opacity, bottom-right; tl when bugpos is tl)
sub setBug(ch as Dynamic)
    bg = m.top.findNode("chBug")
    if bg = invalid then return
    if ch = invalid or ch.bug = invalid or ch.bug = "" or (ch.lock and not perksOn())
        bg.visible = false
        return
    end if
    if ch.bp = "tl" then bg.translation = [77, 54] else bg.translation = [1613, 950]
    if bg.uri <> ch.bug then bg.uri = ch.bug
    bg.visible = true
end sub
