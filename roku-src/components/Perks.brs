' ---------- Cable Perks: same rules as perks.js against perks.json ----------
' A code is valid when cyrb53("cableperks:" + NORMALIZED) is in codes (31 days on this device from when it is entered)
' or in forever (Founder, lifetime), and not in revoked. Registry "cable2"/"perks" = {h, until (unix s, 0 = lifetime), life}.
sub perksInit()
    m.perksCfg = invalid
    m.perksPending = ""
    m.perksSt = cbRegGet("cable2", "perks")
    if type(m.perksSt) <> "roAssociativeArray" then m.perksSt = invalid
    m.top.findNode("perksList").observeField("itemSelected", "onPerksSelected")
    fetchJson(m.perksUrl, "perks", "onPerksCfg")
end sub

sub onPerksCfg(ev as Object)
    t = takeTask(ev)
    if t.error <> "" or t.obj = invalid
        if m.perksPending <> ""
            m.perksPending = ""
            showDialog("Couldn't check your code", "Cable couldn't reach the Perks list (" + t.error + "). Check the internet connection and try again.", ["OK"], "")
        end if
        return
    end if
    m.perksCfg = t.obj
    if type(m.perksCfg.codes) <> "roArray" then m.perksCfg.codes = []
    if type(m.perksCfg.forever) <> "roArray" then m.perksCfg.forever = []
    if type(m.perksCfg.revoked) <> "roArray" then m.perksCfg.revoked = []
    st = m.perksSt
    if st <> invalid and st.h <> invalid
        h = cbStr(st.h)
        okCode = cbInList(m.perksCfg.codes, h) or cbInList(m.perksCfg.forever, h)
        if not okCode or cbInList(m.perksCfg.revoked, h)
            perksClear()
        else
            life = cbInList(m.perksCfg.forever, h)
            if life <> cbTrue(st.life)
                st.life = life
                if life then st.until = 0 else st.until = cbNowSec() + 31 * 86400
                cbRegPut("cable2", "perks", st)
            end if
        end if
    end if
    if m.perksPending <> ""
        c = m.perksPending
        m.perksPending = ""
        perksEnter(c)
    end if
    updateWho()
    if m.cur = "perksScreen" then openPerks()
end sub

function perksOn() as Boolean
    st = m.perksSt
    if st = invalid or st.h = invalid then return false
    if cbTrue(st.life) then return true
    return cbNum(st.until) > cbNowSec()
end function

function perksDaysLeft() as Integer
    if not perksOn() then return 0
    s = cbNum(m.perksSt.until) - cbNowSec()
    d = Int(s / 86400)
    if d * 86400 < s then d = d + 1
    return d
end function

function perksLabel() as String
    if not perksOn() then return "Not a member"
    if cbTrue(m.perksSt.life) then return "Founder " + Chr(183) + " Lifetime"
    d = perksDaysLeft()
    if d = 1 then return "Member " + Chr(183) + " 1 day left"
    return "Member " + Chr(183) + " " + d.toStr() + " days left"
end function

sub openPerks()
    items = ["Enter a code"]
    if perksOn() then items.push("Remove code from this Roku")
    items.push("Back to menu")
    m.perksItems = items
    m.top.findNode("perksList").content = listContent(items)
    st = m.top.findNode("perksStatus")
    sb = m.top.findNode("perksSub")
    if perksOn()
        st.text = perksLabel()
        if cbTrue(m.perksSt.life)
            sb.text = "Thank you for founding Cable. Your code never expires on this Roku."
        else
            d = CreateObject("roDateTime")
            d.FromSeconds(Int(cbNum(m.perksSt.until)))
            d.ToLocalTime()
            sb.text = "Your membership on this Roku runs through " + d.AsDateString("short-month-no-weekday") + ". Codes last 31 days on each device from when they're entered."
        end if
    else
        st.text = "Cable Perks"
        price = "$10"
        how = ""
        if m.perksCfg <> invalid
            if m.perksCfg.price <> invalid then price = cbStr(m.perksCfg.price)
            if m.perksCfg.cashtag <> invalid then how = "Cash App " + cbStr(m.perksCfg.cashtag)
            if m.perksCfg.venmo <> invalid
                if how <> "" then how = how + " or "
                how = how + "Venmo " + cbStr(m.perksCfg.venmo)
            end if
        end if
        sb.text = "Support Cable and unlock member extras for " + price + "."
        if how <> "" then sb.text = sb.text + " Get a code with " + how + ", then enter it here."
    end if
    info = "ON ROKU WITH PERKS" + Chr(10)
    info = info + Chr(8226) + "  Members-Only channels, like ch 398 Members-Only Movie Night" + Chr(10)
    info = info + Chr(8226) + "  Founder codes: lifetime membership" + Chr(10)
    info = info + Chr(8226) + "  Your status shows at the top of every screen" + Chr(10) + Chr(10)
    info = info + "IN THE CABLE WEB APP ONLY (for now)" + Chr(10)
    info = info + "Multiview, Watch Party, Pause & Rewind live TV and Cable Wrapped." + Chr(10) + Chr(10)
    info = info + "chasebdillard-ai.github.io/cable"
    m.top.findNode("perksInfo").text = info
    showScreen("perksScreen")
end sub

sub onPerksSelected()
    i = m.top.findNode("perksList").itemSelected
    b = m.perksItems[i]
    if b = "Enter a code"
        showKeyboard("Cable Perks code", "Type your code exactly as you got it. Dashes and spaces don't matter.", "", "perksCode")
    else if b = "Remove code from this Roku"
        showDialog("Remove your code?", "Members-Only channels lock again on this Roku. You can enter the code again later.", ["Remove", "Cancel"], "perksClear")
    else
        showHome()
    end if
end sub

sub perksEnter(code as String)
    if code = "" then return
    if cbNormCode(code) = ""
        showDialog("Cable Perks", "Type your code first.", ["OK"], "")
        return
    end if
    if m.perksCfg = invalid
        m.perksPending = code
        setBusy("Checking your code...")
        fetchJson(m.perksUrl, "perks", "onPerksCfg")
        return
    end if
    setBusy("")
    h = cbPerksHash(code)
    if cbInList(m.perksCfg.revoked, h)
        showDialog("Cable Perks", "That code has been turned off.", ["OK"], "")
        return
    end if
    life = cbInList(m.perksCfg.forever, h)
    if not life and not cbInList(m.perksCfg.codes, h)
        showDialog("Cable Perks", "That code didn't work. Check it and try again.", ["OK"], "")
        return
    end if
    now = cbNowSec()
    keep = now + 31 * 86400
    if life then keep = 0
    if not life and m.perksSt <> invalid and cbStr(m.perksSt.h) = h and cbNum(m.perksSt.until) > now then keep = cbNum(m.perksSt.until)
    m.perksSt = {h: h, until: keep, life: life, at: now}
    cbRegPut("cable2", "perks", m.perksSt)
    updateWho()
    msg = "Members-Only channels are unlocked on this Roku."
    if life then msg = "Founder " + Chr(183) + " Lifetime. " + msg else msg = msg + " " + perksLabel() + "."
    showDialog("Welcome to Cable Perks", msg, ["OK"], "")
    if m.cur = "perksScreen" then openPerks()
end sub

sub perksClear()
    m.perksSt = invalid
    cbRegDel("cable2", "perks")
    updateWho()
    if m.cur = "perksScreen" then openPerks()
end sub
