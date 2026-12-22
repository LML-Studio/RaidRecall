-- Offline Lua 5.1. Exercise the runtime data and the language fallback paths.
local source = assert(io.open("RaidRecall/Locale.lua","rb"))
local rows, seen = 0, {}
for line in source:lines() do
    local key, list=line:match('^    %["(.*)"%] = {(.*)},$')
    if key then
        assert(not seen[key],key)
        seen[key]=true
        local count=0
        for word in list:gmatch('"([^"]*)"') do
            count=count+1
            -- %c can match UTF-8 continuation bytes on Windows.
            assert(word~="" and not word:find("[|%z\1-\31\127]"),key)
        end
        assert(count==7,key)
        rows=rows+1
    end
end
source:close()
assert(rows>=270)
local original=GetLocale
local wanted={frFR="Effectif",esES="Plantel",esMX="Plantel",deDE="Kader",
    ptBR="Equipe",ruRU="Состав",zhCN="阵容",zhTW="陣容",enUS="Roster",enGB="Roster",xxXX="Roster"}
for code,expected in pairs(wanted) do
    GetLocale=function() return code end
    local R={}
    assert(loadfile("RaidRecall/Locale.lua"))("RaidRecall",R)
    assert(R.L("Roster")=="Roster" and R.L(nil)=="" and R.L(7)=="7")
    assert(#R.languages==9 and R.languages[1][1]=="enUS" and R.languages[1][2]=="English")
    R.db={settings={locale="auto"}}
    assert(R.L("Roster")==expected,code)
    R.db.settings.locale=code
    assert(R.L("Roster")==expected,code)
    for key in pairs(seen) do
        assert(R.L(R.Raw(key))==key,key)
        assert(type(R.L(key))=="string" and R.L(key)~="",key)
    end
    assert(R.L("Étoile du Nord-Realm")=="Étoile du Nord-Realm")
    assert(R.L(R.Raw("Raid week"))=="Raid week")
    assert(R.L(R.Raw("|cffaaaaaaTank|r"))=="|cffaaaaaaTank|r")
    R.db.settings.locale="enUS"
    for key in pairs(seen) do assert(R.L(key)==key,key) end
end
GetLocale=function() error("Unavailable") end
local fallback={db={settings={locale="auto"}}}
assert(loadfile("RaidRecall/Locale.lua"))("RaidRecall",fallback)
assert(fallback.L("Roster")=="Roster")
GetLocale=original
print("Locale checks passed",rows,"keys",rows*7,"localized values")
