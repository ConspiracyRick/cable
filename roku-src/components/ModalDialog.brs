' Cable Porcelain modal dialog with a row of buttons. MainScene reads choice (button index) when closed fires.
sub init()
    m.sel = 0
    m.btns = m.top.findNode("btns")
    m.top.buttons = ["OK"]
end sub

sub onText()
    m.top.findNode("dlgTitle").text = m.top.title
    m.top.findNode("dlgMsg").text = m.top.message
end sub

sub onButtons()
    m.btns.removeChildrenIndex(m.btns.getChildCount(), 0)
    b = m.top.buttons
    if b = invalid or b.count() = 0 then b = ["OK"]
    w = Int((1080 - 24 * (b.count() - 1)) / b.count())
    if w > 340 then w = 340
    x = 1080 - (w * b.count() + 24 * (b.count() - 1))
    for i = 0 to b.count() - 1
        g = CreateObject("roSGNode", "Group")
        g.translation = [x + i * (w + 24), 0]
        r = CreateObject("roSGNode", "Rectangle")
        r.width = w
        r.height = 72
        r.id = "bg"
        g.appendChild(r)
        l = CreateObject("roSGNode", "Label")
        l.width = w
        l.height = 72
        l.horizAlign = "center"
        l.vertAlign = "center"
        l.text = b[i]
        l.color = "0xF4F6FBFF"
        f = CreateObject("roSGNode", "Font")
        f.uri = "pkg:/fonts/nunito-bold.ttf"
        f.size = 30
        l.font = f
        g.appendChild(l)
        m.btns.appendChild(g)
    end for
    m.sel = 0
    paint()
end sub

sub paint()
    for i = 0 to m.btns.getChildCount() - 1
        r = m.btns.getChild(i).getChild(0)
        if i = m.sel then r.color = "0x3D8BFFFF" else r.color = "0x1A2660FF"
    end for
end sub

function onKeyEvent(key as String, press as Boolean) as Boolean
    if not press then return true
    n = m.btns.getChildCount()
    if key = "left" and m.sel > 0
        m.sel = m.sel - 1
        paint()
    else if key = "right" and m.sel < n - 1
        m.sel = m.sel + 1
        paint()
    else if key = "OK"
        m.top.choice = m.sel
        m.top.closed = true
    else if key = "back"
        m.top.choice = n - 1
        m.top.closed = true
    end if
    return true ' swallow everything else while open
end function
