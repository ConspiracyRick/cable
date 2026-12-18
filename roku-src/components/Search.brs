' Cable Roku 3.0 Search (web #search): typed search with the on-screen keyboard (or a phone / Roku app keyboard,
' or voice through the Roku keyboard), across channels (number, name, call letters), shows, actors and every
' On Demand program including archive-only network items (SearchTask over od3/s).

sub searchShow(opt as Dynamic)
    g = screenGroup("search")
    previewStop()
    if not cbTrue(m.sBuilt) or g.getChildCount() = 0
        clearKids(g)
        m.sG = g.createChild("Group")
        m.sResG = g.createChild("Group")
        m.sBuilt = true
        m.sQ = ""
        m.sZone = "kbd"
        m.sR = 0
        m.sC = 0
        m.sRes = []
        m.sResRow = 0
        m.sResCol = {}
        m.sProg = invalid
    end if
    if m.searchTask = invalid
        m.searchTask = CreateObject("roSGNode", "SearchTask")
        m.searchTask.base = m.base
        m.searchTask.observeField("results", "onSearchResults")
        m.searchTask.control = "run"
    end if
    metaNeed("searchMetaReady")
    if opt <> invalid and opt.q <> invalid
        m.sQ = cbStr(opt.q)
        searchRun()
    end if
    searchRender()
end sub

function searchKeys() as Object
    return [["A", "B", "C", "D", "E", "F", "G", "H", "I"], ["J", "K", "L", "M", "N", "O", "P", "Q", "R"], ["S", "T", "U", "V", "W", "X", "Y", "Z", "0"], ["1", "2", "3", "4", "5", "6", "7", "8", "9"], ["SPACE", "DEL", "CLEAR"]]
end function

sub searchRender()
    g = m.sG
    clearKids(g)
    resMode = (m.sZone = "res")
    mkLbl(g, "Search", 96, 140, 1000, 54, "h", 800, 46, tc("txt"))
    mkShape(g, "r15", 96, 216, 1256, 74, "0x121C48FF")
    if m.sQ = ""
        mkLbl(g, "Channel number, channel, show, movie or actor", 124, 216, 1200, 74, "b", 600, 25, cbAlpha(tc("txt2"), 0.7), "left", "center")
    else
        mkLbl(g, m.sQ + "_", 124, 216, 1200, 74, "b", 600, 25, "0xFFFFFFFF", "left", "center")
    end if
    foc = (m.sZone = "mic" and not m.navF)
    if foc then mkSurf(g, "btnF", 1365, 222, 84, 62) else mkSurf(g, "btn", 1365, 222, 84, 62)
    ic = tc("btn")
    if foc then ic = tc("focus")
    mkIcon(g, "mic", 1394, 240, 26, ic)
    if resMode
        ' results take the keyboard's place: redraw them (with the focused card) on every move.
        ' (3.0.3 returned here without redrawing, so Down from the keyboard never showed a focused result.)
        searchResDraw()
        return
    end if
    rows = searchKeys()
    for r = 0 to rows.count() - 1
        for c = 0 to rows[r].count() - 1
            x = 96 + c * 154
            y = 308 + r * 58
            f = (m.sZone = "kbd" and r = m.sR and c = m.sC and not m.navF)
            if f
                mkSurf(g, "focus", x - 3, y - 1, 150, 53)
                mkLbl(g, rows[r][c], x, y, 144, 51, "b", 700, 20, tc("focus"), "center", "center")
            else
                mkShape(g, "r12", x, y, 144, 51, cbAlpha("0xFFFFFFFF", 0.08))
                mkLbl(g, rows[r][c], x, y, 144, 51, "b", 700, 20, "0xFFFFFFFF", "center", "center")
            end if
        end for
    end for
    searchResDraw()
end sub

' result rows: {t, items: [{kind: ch|show|person|prog, l, s, art, ...}]}
sub searchResDraw()
    g = m.sResG
    clearKids(g)
    resMode = (m.sZone = "res")
    y0 = 613
    if resMode then y0 = 316
    if m.sQ = ""
        mkPara(g, "Try a channel number (75), a channel (TLC), a show on now (Cops) or an actor.", 96, y0, 1728, 82, "b", 400, 22, tc("mut"), 2)
        return
    end if
    if m.sRes.count() = 0
        t = "Searching" + Chr(8230)
        if m.sProg <> invalid and m.sProg.q = cbNorm(m.sQ) then t = "No results for " + Chr(8220) + m.sQ + Chr(8221) + "."
        mkLbl(g, t, 96, y0, 1728, 40, "b", 400, 22, tc("mut"))
        return
    end if
    r0 = 0
    if resMode then r0 = m.sResRow - 1
    if r0 < 0 then r0 = 0
    y = y0
    for r = r0 to m.sRes.count() - 1
        if y > 1000 then exit for
        row = m.sRes[r]
        mkLbl(g, row.t, 96, y, 1500, 34, "b", 700, 26, tc("h2"))
        col = 0
        if m.sResCol[r.toStr()] <> invalid then col = m.sResCol[r.toStr()]
        rf = (resMode and r = m.sResRow and not m.navF)
        first = col - 2
        if first < 0 or not rf then first = 0
        x = 96
        for i = first to row.items.count() - 1
            if x > 1820 then exit for
            searchCard(g, row.items[i], x, y + 44, rf and i = col)
            x = x + 446
        end for
        y = y + 178
    end for
end sub

sub searchCard(g as Object, it as Object, x as Double, y as Double, foc as Boolean)
    if foc then mkSurf(g, "focus", x, y, 430, 116) else mkSurf(g, "card", x, y, 430, 116)
    col = tc("ct")
    sc = tc("cs")
    if foc
        col = tc("focus")
        sc = tc("focus")
    end if
    tx = x + 16
    if it.kind = "ch"
        mkChLogo(g, it.c, x + 12, y + 28, 120, 60, 20)
        tx = x + 146
    else if it.art <> invalid and it.art <> ""
        mkPoster(g, it.art, x + 6, y + 6, 180, 104, "scaleToFill")
        tx = x + 198
    end if
    mkPara(g, it.l, tx, y + 14, x + 414 - tx, 56, "b", 600, 20, col, 2)
    mkLbl(g, it.s, tx, y + 76, x + 414 - tx, 24, "b", 400, 16, sc)
end sub

sub searchKey(k as String)
    if m.sZone = "res"
        searchResKey(k)
        return
    end if
    if m.sZone = "mic"
        if k = "ok"
            searchVoice()
        else if k = "down"
            m.sZone = "kbd"
            searchRender()
        else if k = "up"
            navFocus()
        end if
        return
    end if
    rows = searchKeys()
    if k = "up"
        if m.sR = 0
            m.sZone = "mic"
        else
            m.sR = m.sR - 1
        end if
    else if k = "down"
        if m.sR < rows.count() - 1
            m.sR = m.sR + 1
            if m.sC >= rows[m.sR].count() then m.sC = rows[m.sR].count() - 1
        else if m.sRes.count() > 0
            m.sZone = "res"
            m.sResRow = 0
        end if
    else if k = "left" and m.sC > 0
        m.sC = m.sC - 1
    else if k = "right"
        if m.sC < rows[m.sR].count() - 1 then m.sC = m.sC + 1
    else if k = "ok"
        lab = rows[m.sR][m.sC]
        if lab = "SPACE"
            searchType(" ")
        else if lab = "DEL"
            if Len(m.sQ) > 0 then m.sQ = Left(m.sQ, Len(m.sQ) - 1)
            searchArm()
        else if lab = "CLEAR"
            m.sQ = ""
            m.sRes = []
            searchRender()
        else
            searchType(LCase(lab))
        end if
        return
    else if k = "rw"
        if Len(m.sQ) > 0 then m.sQ = Left(m.sQ, Len(m.sQ) - 1)
        searchArm()
        return
    else if k = "pp" or k = "menu"
        searchVoice()
        return
    else
        return
    end if
    searchRender()
end sub

sub searchResKey(k as String)
    if m.sRes.count() = 0
        ' results went away (query changed): back to the keyboard
        m.sZone = "kbd"
        searchRender()
        return
    end if
    if m.sResRow >= m.sRes.count() then m.sResRow = m.sRes.count() - 1
    if m.sResRow < 0 then m.sResRow = 0
    row = m.sRes[m.sResRow]
    key = m.sResRow.toStr()
    col = 0
    if m.sResCol[key] <> invalid then col = m.sResCol[key]
    if col > row.items.count() - 1 then col = row.items.count() - 1
    if col < 0 then col = 0
    m.sResCol[key] = col
    if k = "up"
        if m.sResRow = 0
            m.sZone = "kbd"
            m.sR = 4
            m.sC = 0
            searchRender()
            return
        end if
        m.sResRow = m.sResRow - 1
    else if k = "down"
        if m.sResRow < m.sRes.count() - 1 then m.sResRow = m.sResRow + 1
    else if k = "left"
        if col > 0 then m.sResCol[key] = col - 1
    else if k = "right"
        if col < row.items.count() - 1 then m.sResCol[key] = col + 1
    else if k = "ok"
        if col < row.items.count() then searchOpen(row.items[col])
        return
    else if k = "rw"
        if Len(m.sQ) > 0 then m.sQ = Left(m.sQ, Len(m.sQ) - 1)
        searchArm()
        return
    else
        return
    end if
    searchRender()
end sub

function searchBack() as Boolean
    if m.sZone = "res"
        m.sZone = "kbd"
        searchRender()
        return true
    end if
    if m.sQ <> ""
        m.sQ = ""
        m.sRes = []
        searchRender()
        return true
    end if
    return false
end function

sub searchOpen(it as Object)
    if it.kind = "ch"
        tune(it.c)
    else if it.kind = "show"
        go("od", {key: "sh_" + it.k.toStr()})
    else if it.kind = "person"
        go("od", {key: "p_" + it.k.toStr()})
    else if it.kind = "prog"
        rpos = 0
        cw = m.pd.cw[it.ci.toStr()]
        if cw <> invalid then rpos = cbNum(cw[0])
        vodPlay(it.ci, rpos, invalid)
    end if
end sub

' a typed character (on-screen keys, phone keyboard, Roku mobile app)
sub searchType(ch as String)
    if Len(m.sQ) >= 40 then return
    m.sQ = m.sQ + ch
    searchArm()
end sub

sub searchArm()
    searchLocal()
    searchRender()
    if m.sDeb = invalid
        m.sDeb = CreateObject("roSGNode", "Timer")
        m.sDeb.duration = 0.6
        m.sDeb.observeField("fire", "searchRun")
    end if
    m.sDeb.control = "stop"
    m.sDeb.control = "start"
end sub

sub searchRun()
    searchLocal()
    q = cbNorm(m.sQ)
    if q <> "" and m.searchTask <> invalid then m.searchTask.query = q
    if m.mode = "search" then searchRender()
end sub

' channels, shows and people match on the device straight away
sub searchLocal()
    q = cbNorm(m.sQ)
    rows = []
    if q = ""
        m.sRes = []
        return
    end if
    chs = []
    if m.CH <> invalid
        isNum = (Val(q) > 0 and Val(q).toStr() = q)
        for each c in m.CH
            if chs.count() >= 16 then exit for
            hit = false
            if isNum
                hit = (Left(c.n, Len(q)) = q)
            else
                if c.nn = invalid then c.nn = cbNorm(c.name + " " + c.call + " " + cbStr(c.aka))
                hit = Instr(1, c.nn, q) > 0
            end if
            if hit and (not pfIsKids() or c.kids)
                p = chProg(c, cbNowSec())
                s = tagSub(c)
                if p <> invalid then s = "On now: " + progTitle(p)
                chs.push({kind: "ch", c: c, l: c.n + "  " + c.name, s: s})
            end if
        end for
    end if
    if chs.count() > 0 then rows.push({t: "Channels", items: chs})
    if m.meta <> invalid and m.metaNS = invalid
        m.metaNS = []
        for each s0 in m.meta.shows
            m.metaNS.push(cbNorm(cbStr(s0[0])))
        end for
        m.metaNP = []
        for each p0 in m.meta.people
            m.metaNP.push(cbNorm(cbStr(p0)))
        end for
    end if
    if m.meta <> invalid and not pfIsKids()
        sh = []
        for k = 0 to m.meta.shows.count() - 1
            s = m.meta.shows[k]
            if Instr(1, m.metaNS[k], q) > 0
                sh.push({kind: "show", k: k, l: cbStr(s[0]), s: Int(cbNum(s[7])).toStr() + " episodes & programs", art: cbStr(s[2])})
                if sh.count() >= 20 then exit for
            end if
        end for
        if sh.count() > 0 then rows.push({t: "Shows", items: sh})
        pp = []
        if Len(q) >= 3
            for k = 0 to m.meta.people.count() - 1
                if Instr(1, m.metaNP[k], q) > 0 and m.meta.people_n[k.toStr()] <> invalid
                    cnt = m.meta.people_n[k.toStr()]
                    pp.push({kind: "person", k: k, l: cbStr(m.meta.people[k]), s: Int(cbNum(cnt[0])).toStr() + " shows " + Chr(183) + " " + Int(cbNum(cnt[1])).toStr() + " programs"})
                    if pp.count() >= 16 then exit for
                end if
            end for
        end if
        if pp.count() > 0 then rows.push({t: "Actors & Actresses", items: pp})
    end if
    if m.sProg <> invalid and m.sProg.q = q and m.sProg.items.count() > 0
        it = []
        for each o in m.sProg.items
            if not pfIsKids() or o.kid = 1
                t = o.t
                s = []
                if o.sh >= 0 and showName(o.sh) <> "" then s.push(showName(o.sh))
                if o.s > 0
                    se = "S" + o.s.toStr()
                    if o.e > 0 then se = se + " E" + o.e.toStr()
                    s.push(se)
                end if
                if o.ty <> "" then s.push(cbTypeName(o.ty))
                if o.yr > 0 then s.push(o.yr.toStr())
                it.push({kind: "prog", ci: o.ci, l: t, s: dotJoin(s), art: cbArt(o.src, o.art)})
            end if
        end for
        if it.count() > 0 then rows.push({t: "On Demand " + Chr(183) + " " + m.sProg.n.toStr() + " programs", items: it})
    end if
    m.sRes = rows
    if m.sResRow >= rows.count() then m.sResRow = 0
end sub

sub onSearchResults()
    r = m.searchTask.results
    if r = invalid then return
    m.sProg = r
    if r.items = invalid then m.sProg.items = []
    if m.mode = "search"
        searchLocal()
        searchRender()
    end if
end sub

sub searchMetaReady()
    if m.mode = "search" and m.sQ <> ""
        searchLocal()
        searchRender()
    end if
end sub

sub searchItemReady(ci as Integer)
end sub

' voice / full keyboard: the Roku keyboard dialog (voice remotes can dictate into it)
sub searchVoice()
    d = CreateObject("roSGNode", "StandardKeyboardDialog")
    if d = invalid then d = CreateObject("roSGNode", "KeyboardDialog")
    if d = invalid then return
    d.title = "Search Cable"
    d.buttons = ["Search", "Cancel"]
    d.text = m.sQ
    d.observeField("buttonSelected", "onSearchVoice")
    m.top.dialog = d
    m.sDlg = d
end sub

sub onSearchVoice()
    d = m.sDlg
    if d = invalid then return
    if d.buttonSelected = 0
        m.sQ = d.text
        searchRun()
    end if
    d.close = true
    m.sDlg = invalid
    if m.mode = "search" then searchRender()
end sub
