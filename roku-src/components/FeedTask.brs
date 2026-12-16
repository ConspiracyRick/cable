' Cable Roku v2.1 JSON fetcher (HTTPS with the Roku CA bundle). Adds a 1-minute cache-buster so GitHub Pages' CDN
' copy is never more than a minute stale, retries once on a network error, and parses JSON on this task thread.
sub init()
    m.top.functionName = "doWork"
end sub

sub doWork()
    url = m.top.url
    sep = "?"
    if Instr(1, url, "?") > 0 then sep = "&"
    d = CreateObject("roDateTime")
    url = url + sep + "m=" + Int(d.AsSeconds() / 60).toStr()
    body = ""
    err = ""
    for attempt = 1 to 2
        r = getUrl(url)
        if r.code = 200
            body = r.body
            err = ""
            exit for
        end if
        if r.code > 0 then err = "HTTP " + r.code.toStr() else err = r.reason
        if r.code = 404 then exit for
        sleep(800)
    end for
    if err = ""
        j = ParseJson(body)
        if j = invalid
            err = "bad JSON"
        else if type(j) = "roArray"
            m.top.arr = j
        else if type(j) = "roAssociativeArray"
            m.top.obj = j
        else
            err = "unexpected JSON"
        end if
    end if
    m.top.error = err
    m.top.done = true
end sub

function getUrl(url as String) as Object
    port = CreateObject("roMessagePort")
    ut = CreateObject("roUrlTransfer")
    ut.SetMessagePort(port)
    ut.SetUrl(url)
    ut.RetainBodyOnError(true)
    ut.EnableEncodings(true)
    if Left(url, 5) = "https"
        ut.SetCertificatesFile("common:/certs/ca-bundle.crt")
        ut.InitClientCertificates()
    end if
    res = {code: 0, reason: "", body: ""}
    if not ut.AsyncGetToString() then return res
    msg = wait(20000, port)
    if type(msg) = "roUrlEvent"
        res.code = msg.GetResponseCode()
        res.reason = msg.GetFailureReason()
        s = msg.GetString()
        if s <> invalid then res.body = s
    else
        ut.AsyncCancel()
        res.reason = "timed out"
    end if
    if res.reason = "" and res.code <= 0 then res.reason = "no connection"
    return res
end function
