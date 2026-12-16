' Cable Roku 3.0 search task: loads the search text once (16 files, ~62,000 programs), then answers every query
' with the best 48 matches (all words must appear, like app.js ji() search) and their catalog rows.
sub init()
    m.top.functionName = "runLoop"
end sub

sub runLoop()
    m.port = CreateObject("roMessagePort")
    m.top.observeField("query", m.port)
    m.lines = invalid
    m.chunks = {}
    m.chunkKeys = []
    while true
        msg = wait(0, m.port)
        if type(msg) = "roSGNodeEvent" and msg.getField() = "query"
            q = m.top.query
            ' only the newest query matters
            while true
                nx = m.port.getMessage()
                if nx = invalid then exit while
                if type(nx) = "roSGNodeEvent" and nx.getField() = "query" then q = nx.getData()
            end while
            doSearch(q)
        end if
    end while
end sub

sub loadText()
    if m.lines <> invalid then return
    m.top.status = "loading"
    m.lines = []
    n = 16
    j = ParseJson(getUrl(m.top.base + "od3/s/n.json"))
    if j <> invalid and j.chunks <> invalid then n = j.chunks
    for i = 0 to n - 1
        t = getUrl(m.top.base + "od3/s/" + i.toStr() + ".txt")
        for each ln in t.Split(Chr(10))
            k = Instr(1, ln, Chr(9))
            if k > 1 then m.lines.push([Left(ln, k - 1), Val(Mid(ln, k + 1))])
        end for
    end for
    m.top.status = "ready"
end sub

sub doSearch(q as String)
    q = q.Trim()
    if q = ""
        m.top.results = {q: "", n: 0, items: []}
        return
    end if
    loadText()
    words = []
    for each w in q.Split(" ")
        if w <> "" then words.push(w)
    end for
    hits = []
    total = 0
    for each ln in m.lines
        s = ln[0]
        ok = true
        for each w in words
            if Instr(1, s, w) = 0
                ok = false
                exit for
            end if
        end for
        if ok
            total = total + 1
            sc = 0
            if Left(s, Len(q)) = q then sc = 3
            if Instr(1, " " + s, " " + words[0]) > 0 then sc = sc + 1
            if hits.count() < 600 then hits.push({ci: ln[1], sc: sc})
        end if
    end for
    hits.SortBy("sc", "r")
    out = []
    for each h in hits
        if out.count() >= 48 then exit for
        r = row(h.ci)
        if r <> invalid
            o = {ci: h.ci, t: str1(r[1]), d: num(r[2]), sh: -1, s: num(r[5]), e: num(r[6]), ty: str1(r[7]), yr: num(r[8]), art: "", kid: 1, src: str1(r[0]), net: num(r[3])}
            if r[4] <> invalid then o.sh = num(r[4])
            if r.count() > 12 then o.art = str1(r[12])
            if r.count() > 13 then o.kid = num(r[13])
            if r.count() > 14 and num(r[14]) = 1
                ' dead link: hidden like heal.js
            else
                out.push(o)
            end if
        end if
    end for
    m.top.results = {q: q, n: total, items: out}
end sub

function row(ci as Integer) as Dynamic
    n = Int(ci / 1000)
    key = n.toStr()
    c = m.chunks[key]
    if c = invalid
        c = ParseJson(getUrl(m.top.base + "od3/i/" + key + ".json"))
        if type(c) <> "roArray" then return invalid
        m.chunks[key] = c
        m.chunkKeys.push(key)
        while m.chunkKeys.count() > 10
            m.chunks.Delete(m.chunkKeys.Shift())
        end while
    end if
    k = ci - n * 1000
    if k < 0 or k >= c.count() then return invalid
    return c[k]
end function

function num(v as Dynamic) as Integer
    if v = invalid then return 0
    t = type(v)
    if t = "roString" or t = "String" then return Int(Val(v))
    if t = "roInt" or t = "roInteger" or t = "Integer" or t = "roFloat" or t = "Float" or t = "Double" or t = "roDouble" or t = "LongInteger" then return Int(v)
    return 0
end function

function str1(v as Dynamic) as String
    if v = invalid then return ""
    t = type(v)
    if t = "roString" or t = "String" then return v
    return ""
end function

function getUrl(url as String) as String
    for attempt = 1 to 2
        ut = CreateObject("roUrlTransfer")
        ut.SetCertificatesFile("common:/certs/ca-bundle.crt")
        ut.InitClientCertificates()
        ut.EnableEncodings(true)
        ut.SetUrl(url)
        s = ut.GetToString()
        if s <> "" then return s
        sleep(500)
    end for
    return ""
end function
