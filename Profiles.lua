local _, ns = ...
ns.RegisterProfiles({
    title="Rested Ledger", note="Display preferences only. Rested XP, ranks and character history stay separate.",
    defaults={mode="current", sort="full", hideMax=false}, account=true,
    rules={mode={"current","account"}, sort={"full","name"}},
    ready=function() return ns.db end,
    read=function() return ns.db end,
    write=function(v)
        ns.db.mode, ns.db.sort, ns.db.hideMax = v.mode, v.sort, v.hideMax
        ns.OnChanged()
    end,
    panel={
        {"mode","Show",{"current","account"},function(v) return v=="current" and "This character" or "Account" end},
        {"sort","Sort",{"full","name"},function(v) return v=="full" and "Most rested" or "Name" end},
        {"hideMax","Hide max level"},
    },
})
