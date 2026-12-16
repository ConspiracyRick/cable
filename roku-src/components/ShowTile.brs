sub init()
    m.ring = m.top.findNode("ring")
end sub

sub onContent()
    c = m.top.itemContent
    if c = invalid then return
    m.top.findNode("art").uri = c.hdPosterUrl
    m.top.findNode("name").text = c.title
    m.top.findNode("sub").text = c.description
end sub

sub onFocus()
    if m.top.focusPercent > 0.5 then m.ring.color = "0x4F9BFFFF" else m.ring.color = "0x4F9BFF00"
end sub
