Config = Config or {}
------------------------------
---------- [BUSINESS TABLET] ----------

Config.BusinessTablet = {
    Enabled = true,
    OpenCommand = "businesstablet",
    TabletItem = "businesstablet",
    RegisterUsableItem = true,
    AdvancedLogs = {
        Enabled = true,
        File = "business_logs.json",
        MaxEntries = 150,
        PageSize = 15,
    },
    Access = {
        ownerAlwaysFull = true,
        bossAlwaysFull = true,
        minGradeForTablet = 0,
        minGradeForFinance = 2,
        minGradeForCrew = 3,
        minGradeForSettings = 4,
    },
}
