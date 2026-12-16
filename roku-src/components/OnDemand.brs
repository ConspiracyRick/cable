' ---------- On Demand: od/index.json shows grid -> od/<f> episode list -> player (same retry dialog) ----------
sub openOnDemand()
    g = m.top.findNode("odGrid")
    if not m.odObs
        g.observeField("itemSelected", "onShowSelected")
        m.top.findNode("epList").observeField("itemSelected", "onEpSelected")
        m.odObs = true
    end if
    if m.odIndex <> invalid
        showScreen("odScreen")
        return
    end if
    setBusy("Loading On Demand...")
    fetchJson(m.base + "od/index.json", "odindex", "onOdIndex")
end sub

sub onOdIndex(ev as Object)
    t = takeTask(ev)
    setBusy("")
    if t.error <> "" or t.arr = invalid or t.arr.count() = 0
        er = t.error
        if er = "" then er = "empty list"
        showDialog("Couldn't load On Demand", "The show list didn't load (" + er + "). Try again in a moment.", ["OK"], "")
        return
    end if
    m.odIndex = []
    root = CreateObject("roSGNode", "ContentNode")
    for each s in t.arr
        if type(s) = "roAssociativeArray" and s.f <> invalid
            m.odIndex.push({show: cbStr(s.show), f: cbStr(s.f), img: cbStr(s.img), n: cbNum(s.n)})
            c = root.createChild("ContentNode")
            c.title = cbStr(s.show)
            c.hdPosterUrl = cbStr(s.img)
            k = Int(cbNum(s.n))
            if k = 1 then c.description = "1 episode" else c.description = k.toStr() + " episodes"
        end if
    end for
    m.top.findNode("odGrid").content = root
    showScreen("odScreen")
end sub

sub onShowSelected()
    i = m.top.findNode("odGrid").itemSelected
    if i < 0 or i >= m.odIndex.count() then return
    m.odShow = m.odIndex[i].show
    setBusy("Loading " + m.odShow + "...")
    fetchJson(m.base + "od/" + m.odIndex[i].f, "odshow", "onOdShow")
end sub

sub onOdShow(ev as Object)
    t = takeTask(ev)
    setBusy("")
    if t.error <> "" or t.arr = invalid or t.arr.count() = 0
        showDialog("Couldn't open " + m.odShow, "The episode list didn't load (" + t.error + ").", ["OK"], "")
        return
    end if
    m.odEps = []
    items = []
    for each e in t.arr
        if type(e) = "roArray" and e.count() >= 3
            m.odEps.push(e)
            ln = (m.odEps.count()).toStr() + ".  " + cbStr(e[2])
            if e.count() >= 4 and cbNum(e[3]) > 0 then ln = ln + "   " + Chr(183) + "   " + cbDur(cbNum(e[3]))
            if cbStr(e[1]) = "yt" then ln = ln + "   " + Chr(183) + "   YouTube"
            items.push(ln)
        end if
    end for
    m.top.findNode("epShow").text = m.odShow
    m.top.findNode("epList").content = listContent(items)
    showScreen("epScreen")
end sub

sub onEpSelected()
    i = m.top.findNode("epList").itemSelected
    if i < 0 or i >= m.odEps.count() then return
    odStart(i)
end sub

sub odStart(i as Integer)
    playerSetup()
    stopVideo()
    m.playMode = "od"
    setBug(invalid)
    m.odIdx = i
    m.odResume = 0
    m.retries = 0
    ep = m.odEps[i]
    if cbStr(ep[1]) = "yt" or cbStr(ep[1]) = "ytlive"
        launchYouTube(cbStr(ep[0]))
        return
    end if
    showScreen("playerScreen")
    odPlayCurrent(0)
end sub

sub odPlayCurrent(resume as Dynamic)
    ep = m.odEps[m.odIdx]
    kind = cbStr(ep[1])
    if kind <> "hls" then kind = "mp4"
    off = 0
    if resume <> invalid then off = cbNum(resume)
    playVideo(cbStr(ep[0]), kind, off, false, cbStr(ep[2]))
    remoteInfo(m.odShow + ": " + cbStr(ep[2]))
    showInfo()
end sub

' auto = true when an episode ended normally (not used to skip a failing one)
sub odNext(auto as Boolean)
    i = m.odIdx + 1
    while i < m.odEps.count()
        k = cbStr(m.odEps[i][1])
        if k <> "yt" and k <> "ytlive" then exit while
        i = i + 1
    end while
    if i >= m.odEps.count()
        playerBack()
        showDialog("That's the last episode", "You've reached the end of " + m.odShow + " on Cable.", ["OK"], "")
        return
    end if
    m.odIdx = i
    m.odResume = 0
    m.retries = 0
    odPlayCurrent(0)
end sub
