' ---------- Live Guide: guide.json once, ch/<id>.json lazily for the rows around the focus ----------
sub loadGuide()
    setBusy("Loading the guide...")
    fetchJson(m.base + "guide.json", "guide", "onGuideLoaded")
end sub

sub onGuideLoaded(ev as Object)
    t = takeTask(ev)
    setBusy("")
    if t.error <> "" or t.obj = invalid or type(t.obj.ch) <> "roArray"
        er = t.error
        if er = "" then er = "no channels"
        showDialog("Couldn't load the guide", "Cable couldn't reach its channel guide (" + er + "). Check the Roku's internet connection.", ["Try again", "Back"], "retryGuide")
        return
    end if
    m.channels = []
    m.chById = {}
    for each c in t.obj.ch
        if type(c) = "roAssociativeArray" and cbStr(c.k) <> "web" and c.id <> invalid
            ch = {n: c.n, id: cbStr(c.id), name: cbStr(c.name), logo: cbStr(c.logo), k: cbStr(c.k), lock: (cbNum(c.lock) = 1), bug: cbStr(c.bug), bp: cbStr(c.bp)}
            m.chById[ch.id] = m.channels.count()
            m.channels.push(ch)
        end if
    end for
    m.guideRoot = true
    if m.guideWant
        m.guideWant = false
        openGuide()
    end if
end sub

sub openGuide()
    if m.channels = invalid
        m.guideWant = true
        loadGuide()
        return
    end if
    gl = m.top.findNode("guideList")
    if not m.guideObs
        gl.observeField("itemFocused", "onGuideFocused")
        gl.observeField("itemSelected", "onGuideSelected")
        m.guideObs = true
    end if
    m.gList = []
    root = CreateObject("roSGNode", "ContentNode")
    m.gNodes = []
    for each ch in m.channels
        if not m.favMode or isFav(ch.id)
            m.gList.push(ch)
            n = root.createChild("ContentNode")
            n.addFields({num: cbStr(ch.n), chid: ch.id, kind: ch.k, lock: ch.lock})
            n.title = ch.name
            n.hdPosterUrl = ch.logo
            if isFav(ch.id) then n.starRating = 100 else n.starRating = 0
            m.gNodes.push(n)
            c = cacheGet(ch.id)
            if c <> invalid then applyNow(n, c, cbNowSec())
        end if
    end for
    if m.gList.count() = 0
        showDialog("No favorites yet", "In the Live Guide, highlight a channel and press * to add it to Favorites.", ["OK"], "")
        m.favMode = false
        return
    end if
    gl.content = root
    target = 0
    if m.playCh <> invalid
        target = guideIndexOf(m.playCh.id)
    else if m.prefs <> invalid and m.prefs.last <> invalid
        for i = 0 to m.gList.count() - 1
            if cbStr(m.gList[i].n) = cbStr(m.prefs.last) then target = i
        end for
    end if
    if target < 0 then target = 0
    gl.jumpToItem = target
    showScreen("guideScreen")
    guideEnsure(target)
end sub

function guideIndexOf(id as String) as Integer
    if m.gList = invalid then return -1
    for i = 0 to m.gList.count() - 1
        if m.gList[i].id = id then return i
    end for
    return -1
end function

function guideFocusedChannel() as Dynamic
    if m.gList = invalid then return invalid
    i = m.top.findNode("guideList").itemFocused
    if i < 0 or i >= m.gList.count() then return invalid
    return m.gList[i]
end function

sub onGuideFocused()
    guideEnsure(m.top.findNode("guideList").itemFocused)
end sub

sub onGuideSelected()
    i = m.top.findNode("guideList").itemSelected
    if i < 0 or i >= m.gList.count() then return
    tune(m.gList[i])
end sub

function guideKey(key as String) as Boolean
    gl = m.top.findNode("guideList")
    if key = "channelUp" or key = "channelDown"
        i = gl.itemFocused
        if key = "channelUp" then i = i - 1 else i = i + 1
        if i < 0 then i = m.gList.count() - 1
        if i >= m.gList.count() then i = 0
        gl.jumpToItem = i
        return true
    end if
    return false
end function

sub guideMarkFavs()
    if m.gNodes = invalid then return
    for i = 0 to m.gNodes.count() - 1
        if isFav(m.gList[i].id) then m.gNodes[i].starRating = 100 else m.gNodes[i].starRating = 0
    end for
end sub

' rows i-2 .. i+6 get their schedule; the rest wait until they come into view
sub guideEnsure(i as Integer)
    if m.gList = invalid then return
    for k = i - 2 to i + 6
        if k >= 0 and k < m.gList.count() then chLoad(m.gList[k].id, false)
    end for
end sub

sub guideRefreshVisible()
    if m.gList = invalid then return
    i = m.top.findNode("guideList").itemFocused
    now = cbNowSec()
    for k = i - 3 to i + 7
        if k >= 0 and k < m.gList.count()
            c = cacheGet(m.gList[k].id)
            if c <> invalid then applyNow(m.gNodes[k], c, now)
            if c = invalid then chLoad(m.gList[k].id, false)
        end if
    end for
end sub

sub applyNow(n as Object, j as Object, now as Double)
    r = cbWhatsOn(j, now)
    l1 = ""
    l2 = ""
    p = 0
    if r.mode = "play"
        l1 = r.title
        if r.endAt > now then l1 = l1 + "   " + Chr(183) + "   " + cbDur(r.endAt - now) + " left"
        ' progress within the program: off is seconds in; endAt - now is seconds left
        tot = r.off + (r.endAt - now)
        if tot > 0 then p = r.off / tot
    else if r.mode = "live"
        l1 = "Live now"
        p = 1
    else if r.mode = "slate"
        l1 = "Off air"
        if r.title <> "" then l1 = r.title
    else
        l1 = "Nothing scheduled"
    end if
    if r.nextTitle <> "" and r.nextAt > 0 then l2 = "Next: " + r.nextTitle + "  at " + cbClock(r.nextAt)
    n.shortDescriptionLine1 = l1
    n.shortDescriptionLine2 = l2
    n.fhdPosterUrl = Str(p).Trim()
end sub

' ---------- ch/<id>.json cache (small: the big wrestling feeds are 1.5 MB) ----------
sub chLoad(id as String, force as Boolean)
    if m.chCache = invalid
        m.chCache = {}
        m.chOrder = []
        m.chInflight = {}
        m.chQueue = []
    end if
    if not force and cacheGet(id) <> invalid then return
    if m.chInflight[id] <> invalid then return
    for each q in m.chQueue
        if q = id then return
    end for
    m.chQueue.push(id)
    chPump()
end sub

sub chPump()
    while m.chQueue.count() > 0 and m.chInflight.count() < 3
        id = m.chQueue.Shift()
        m.chInflight[id] = true
        fetchJson(m.base + "ch/" + id + ".json", "ch:" + id, "onChLoaded")
    end while
end sub

sub onChLoaded(ev as Object)
    t = takeTask(ev)
    id = Mid(t.tag, 4)
    m.chInflight.Delete(id)
    er = t.error
    j = invalid
    if er = "" then j = t.obj ' read the field once: every read copies the whole feed across threads
    if j <> invalid
        m.chCache[id] = {j: j, at: cbNowSec()}
        m.chOrder.push(id)
        if m.chOrder.count() > 14
            for k = 0 to m.chOrder.count() - 1
                old = m.chOrder[k]
                if m.playCh = invalid or m.playCh.id <> old
                    m.chOrder.Delete(k)
                    m.chCache.Delete(old)
                    exit for
                end if
            end for
        end if
        now = cbNowSec()
        if m.gList <> invalid
            for k = 0 to m.gList.count() - 1
                if m.gList[k].id = id then applyNow(m.gNodes[k], j, now)
            end for
        end if
    else if m.gList <> invalid
        for k = 0 to m.gList.count() - 1
            if m.gList[k].id = id
                m.gNodes[k].shortDescriptionLine1 = "Schedule unavailable"
            end if
        end for
    end if
    playerOnFeed(id, er, j)
    chPump()
end sub

' cached feed for a channel, or invalid when missing or older than 30 minutes
function cacheGet(id as String) as Dynamic
    if m.chCache = invalid then return invalid
    c = m.chCache[id]
    if c = invalid then return invalid
    if cbNowSec() - c.at > 1800 then return invalid
    return c.j
end function
