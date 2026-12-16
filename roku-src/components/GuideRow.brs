sub init()
    m.card = m.top.findNode("card")
    m.ring = m.top.findNode("ring")
    m.inner = m.top.findNode("inner")
    m.now = m.top.findNode("now")
    m.nxt = m.top.findNode("next")
    m.bar = m.top.findNode("bar")
    m.c = invalid
end sub

sub onContent()
    if m.c <> invalid
        m.c.unobserveFieldScoped("shortDescriptionLine1")
        m.c.unobserveFieldScoped("shortDescriptionLine2")
        m.c.unobserveFieldScoped("fhdPosterUrl")
        m.c.unobserveFieldScoped("starRating")
    end if
    m.c = m.top.itemContent
    if m.c = invalid then return
    m.top.findNode("num").text = m.c.num
    m.top.findNode("name").text = m.c.title
    paintTags()
    m.top.findNode("logo").uri = m.c.hdPosterUrl
    m.c.observeFieldScoped("starRating", "paintTags")
    m.c.observeFieldScoped("shortDescriptionLine1", "onNow")
    m.c.observeFieldScoped("shortDescriptionLine2", "onNow")
    m.c.observeFieldScoped("fhdPosterUrl", "onNow")
    onNow()
end sub

sub paintTags()
    if m.c = invalid then return
    tags = []
    if m.c.starRating = 100 then tags.push("FAVORITE")
    if m.c.lock = true then tags.push("MEMBERS ONLY")
    if m.c.kind = "yt" then tags.push("YOUTUBE")
    if m.c.kind = "hls" then tags.push("LIVE")
    m.top.findNode("tag").text = tags.join("  " + Chr(183) + "  ")
end sub

sub onNow()
    if m.c = invalid then return
    a = m.c.shortDescriptionLine1
    if a = "" then a = "Loading schedule..."
    m.now.text = a
    m.nxt.text = m.c.shortDescriptionLine2
    p = Val(m.c.fhdPosterUrl) ' progress 0..1 rides in an unused string field
    if p < 0 then p = 0
    if p > 1 then p = 1
    m.bar.width = Int(940 * p)
end sub

sub onFocus()
    f = m.top.focusPercent
    if m.top.itemHasFocus then f = 1
    if f > 0.5
        m.ring.color = "0x4F9BFFFF"
        m.inner.color = "0x1A2660FF"
    else
        m.ring.color = "0x4F9BFF00"
        m.inner.color = "0x121C48FF"
    end if
end sub
