' ---------- Profiles: up to 6 names in the registry, each with its own last channel and favorites ----------
' Registry section "cable2": "profiles" = [{id, name, kids}], "active" = id, "p_<id>" = {last: channel number, fav: [channel ids]}
sub profilesInit()
    m.profiles = cbRegGet("cable2", "profiles")
    if type(m.profiles) <> "roArray" then m.profiles = []
    m.profile = invalid
    m.prefs = invalid
    l = m.top.findNode("profList")
    l.observeField("itemSelected", "onProfSelected")
    openProfiles()
end sub

sub saveProfiles()
    cbRegPut("cable2", "profiles", m.profiles)
end sub

sub openProfiles()
    items = []
    for each p in m.profiles
        items.push(p.name)
    end for
    m.profAddIdx = -1
    if m.profiles.count() < 6
        m.profAddIdx = items.count()
        items.push("+  Add profile")
    end if
    m.profImportIdx = items.count()
    items.push("Import from phone")
    l = m.top.findNode("profList")
    l.content = listContent(items)
    act = cbRegGet("cable2", "active")
    for i = 0 to m.profiles.count() - 1
        if act <> invalid and m.profiles[i].id = act then l.jumpToItem = i
    end for
    showScreen("profileScreen")
end sub

sub onProfSelected()
    i = m.top.findNode("profList").itemSelected
    if i < m.profiles.count()
        selectProfile(i)
    else if i = m.profAddIdx
        showKeyboard("Add profile", "Name for this profile (up to 20 letters)", "", "addProfile")
    else if i = m.profImportIdx
        showKeyboard("Import from phone", "In the Cable app on your phone: Settings > Sync profiles to another device > Generate Sync Code. Type the 6-character code here.", "", "importCode")
    end if
end sub

sub selectProfile(i as Integer)
    m.profile = m.profiles[i]
    cbRegPut("cable2", "active", m.profile.id)
    m.prefs = cbRegGet("cable2", "p_" + m.profile.id)
    if type(m.prefs) <> "roAssociativeArray" then m.prefs = {last: invalid, fav: []}
    if type(m.prefs.fav) <> "roArray" then m.prefs.fav = []
    updateWho()
    if m.guideRoot <> invalid then guideMarkFavs()
    showHome()
end sub

sub savePrefs()
    if m.profile = invalid then return
    cbRegPut("cable2", "p_" + m.profile.id, m.prefs)
end sub

function newProfileId() as String
    n = 1
    while true
        ok = true
        for each p in m.profiles
            if p.id = "p" + n.toStr() then ok = false
        end for
        if ok then return "p" + n.toStr()
        n = n + 1
    end while
    return "p1"
end function

sub profileAddNamed(nm as String)
    nm = Left(nm, 20)
    if nm = "" then return
    if m.profiles.count() >= 6
        showDialog("Profiles are full", "Cable keeps up to 6 profiles on a Roku. Delete one first (press * on it).", ["OK"], "")
        return
    end if
    p = {id: newProfileId(), name: nm, kids: false}
    m.profiles.push(p)
    saveProfiles()
    openProfiles()
    m.top.findNode("profList").jumpToItem = m.profiles.count() - 1
end sub

sub profileOptions()
    i = m.top.findNode("profList").itemFocused
    if i < 0 or i >= m.profiles.count() then return
    m.profEdit = i
    showDialog(m.profiles[i].name, "Rename or delete this profile. Deleting removes its favorites from this Roku.", ["Rename", "Delete", "Cancel"], "profEdit")
end sub

sub profileDialog(a as String, c as Integer)
    if a = "profEdit"
        if c = 0
            showKeyboard("Rename profile", "New name", m.profiles[m.profEdit].name, "renameProfile")
        else if c = 1
            showDialog("Delete " + m.profiles[m.profEdit].name + "?", "Its favorites and last channel on this Roku go with it.", ["Delete", "Cancel"], "profDel")
        end if
    else if a = "profDel" and c = 0
        p = m.profiles[m.profEdit]
        cbRegDel("cable2", "p_" + p.id)
        m.profiles.Delete(m.profEdit)
        saveProfiles()
        if m.profile <> invalid and m.profile.id = p.id
            m.profile = invalid
            m.prefs = invalid
        end if
        openProfiles()
    end if
end sub

sub profileRenamed(nm as String)
    nm = Left(nm, 20)
    if nm = "" then return
    m.profiles[m.profEdit].name = nm
    saveProfiles()
    if m.profile <> invalid and m.profile.id = m.profiles[m.profEdit].id then m.profile.name = nm
    openProfiles()
end sub

' ---------- favorites ----------
function isFav(id as String) as Boolean
    if m.prefs = invalid then return false
    return cbInList(m.prefs.fav, id)
end function

sub toggleFav(id as String)
    if m.prefs = invalid then return
    out = []
    found = false
    for each x in m.prefs.fav
        if x = id then found = true else out.push(x)
    end for
    if not found then out.push(id)
    m.prefs.fav = out
    savePrefs()
    guideMarkFavs()
end sub

sub setLastChannel(n as Dynamic)
    if m.prefs = invalid then return
    m.prefs.last = n
    savePrefs()
end sub

' ---------- import from the phone (SyncTask) ----------
sub profileImportCode(code as String)
    if code = "" then return
    setBusy("Importing profiles...")
    t = CreateObject("roSGNode", "SyncTask")
    t.code = code
    t.observeField("done", "onImportDone")
    m.syncTask = t
    t.control = "run"
end sub

sub onImportDone()
    t = m.syncTask
    m.syncTask = invalid
    setBusy("")
    if t = invalid then return
    if t.error <> ""
        showDialog("Couldn't import", t.error, ["OK"], "")
        return
    end if
    added = 0
    merged = 0
    skipped = 0
    for each ip in t.profiles
        hit = -1
        for i = 0 to m.profiles.count() - 1
            if LCase(m.profiles[i].name) = LCase(ip.name) then hit = i
        end for
        if hit < 0 and m.profiles.count() < 6
            m.profiles.push({id: newProfileId(), name: ip.name, kids: ip.kids})
            hit = m.profiles.count() - 1
            added = added + 1
        else if hit >= 0
            merged = merged + 1
        else
            skipped = skipped + 1
        end if
        if hit >= 0
            key = "p_" + m.profiles[hit].id
            pr = cbRegGet("cable2", key)
            if type(pr) <> "roAssociativeArray" then pr = {last: invalid, fav: []}
            if type(pr.fav) <> "roArray" then pr.fav = []
            for each f in ip.fav
                if f <> "" and not cbInList(pr.fav, f) then pr.fav.push(f)
            end for
            cbRegPut("cable2", key, pr)
            if m.profile <> invalid and m.profile.id = m.profiles[hit].id then m.prefs = pr
        end if
    end for
    saveProfiles()
    openProfiles()
    msg = "Added " + added.toStr() + " and updated " + merged.toStr() + " profile(s) with their favorites."
    if skipped > 0 then msg = msg + " " + skipped.toStr() + " didn't fit (6 profiles max)."
    showDialog("Profiles imported", msg, ["OK"], "")
end sub
