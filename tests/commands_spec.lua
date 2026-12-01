local realPrint = print
local printed, toggles

local function loadCommands(db)
    WowStub.reset()
    _G.ForeverBiSDB = db or {}
    _G.ForeverBiSCharDB = nil
    local ns = WowStub.loadFiles({
        "ForeverBiS_Locale.lua",
        "ForeverBiS_Data_Leveling.lua",
        "ForeverBiS_Model.lua",
        "Core/Settings.lua",
        "Core/Catalog.lua",
        "Core/Sources.lua",
        "Core/Lists.lua",
        "Core/Share.lua",
        "Adapters/Items.lua",
        "Adapters/Player.lua",
        "Adapters/Chat.lua",
        "App/Commands.lua",
    })
    ns.Settings.bind()
    toggles = 0
    ns.toggleWindow = function()
        toggles = toggles + 1
    end
    return ns.Commands
end

describe("Commands", function()
    before_each(function()
        printed = {}
        _G.print = function(...)
            table.insert(printed, table.concat({ ... }, " "))
        end
    end)

    after_each(function()
        _G.print = realPrint
        _G.ForeverBiSDB, _G.ForeverBiSCharDB = nil, nil
    end)

    describe("parse", function()
        it("splits the command from its argument in lowercase", function()
            local Commands = loadCommands()
            assert.are.same({ "tooltip", "all", "all" }, { Commands.parse("  Tooltip   ALL  ") })
            assert.are.same({ "tooltip", "", "" }, { Commands.parse("tooltip") })
        end)

        it("keeps everything after the command so a slot name can have several words", function()
            local Commands = loadCommands()
            assert.are.same({ "link", "main", "main hand" }, { Commands.parse("link  Main Hand ") })
        end)

        it("returns empty parts for blank or missing input", function()
            local Commands = loadCommands()
            assert.are.same({ "", "", "" }, { Commands.parse("") })
            assert.are.same({ "", "", "" }, { Commands.parse("   ") })
            assert.are.same({ "", "", "" }, { Commands.parse(nil) })
        end)
    end)

    describe("dispatch", function()
        it("toggles the tooltip block with /bis tooltip", function()
            local Commands = loadCommands()
            Commands.dispatch("tooltip")
            assert.is_false(ForeverBiSDB.tooltip)
            assert.are.same({ "Forever BiS tooltips: off" }, printed)
            assert.are.equal(0, toggles)
        end)

        it("hides and shows the minimap button with /bis minimap", function()
            local Commands = loadCommands()
            Commands.dispatch("minimap")
            assert.is_true(ForeverBiSDB.minimap.hide)
            assert.are.same({ "Forever BiS minimap button: off" }, printed)
            Commands.dispatch("minimap")
            assert.is_false(ForeverBiSDB.minimap.hide)
            assert.are.equal("Forever BiS minimap button: on", printed[2])
            assert.are.equal(0, toggles)
        end)

        it("toggles the BiS stars with /bis stars and refreshes them", function()
            local Commands = loadCommands()
            local refreshes = 0
            WowStub.ns.BisStar = {
                refresh = function()
                    refreshes = refreshes + 1
                end,
            }
            Commands.dispatch("stars")
            assert.is_false(ForeverBiSDB.bisStars)
            assert.are.same({ "Forever BiS stars: off" }, printed)
            Commands.dispatch("Stars")
            assert.is_true(ForeverBiSDB.bisStars)
            assert.are.equal("Forever BiS stars: on", printed[2])
            assert.are.equal(2, refreshes)
            assert.are.equal(0, toggles)
        end)

        it("toggles the BiS stars without the overlay loaded", function()
            local Commands = loadCommands()
            Commands.dispatch("stars")
            assert.are.same({ "Forever BiS stars: off" }, printed)
        end)

        it("keeps /bis dungeon and /bis alerts as they were", function()
            local Commands = loadCommands()
            Commands.dispatch("dungeon")
            Commands.dispatch("alerts")
            assert.is_false(ForeverBiSDB.dungeonNotice)
            assert.is_false(ForeverBiSDB.alerts)
            assert.is_nil(ForeverBiSDB.bisStars)
            assert.are.same({ "Forever BiS dungeon notice: off", "Forever BiS alerts: off" }, printed)
            assert.are.equal(0, toggles)
        end)

        it("keeps /bis tooltip all as the toggle for other classes, now on by default", function()
            local Commands = loadCommands()
            Commands.dispatch("tooltip all")
            assert.is_false(ForeverBiSDB.tooltipClasses)
            assert.are.same({ "Forever BiS tooltips: your class only" }, printed)
            Commands.dispatch("tooltip all")
            assert.is_true(ForeverBiSDB.tooltipClasses)
            assert.are.equal("Forever BiS tooltips: all classes", printed[2])
            assert.is_nil(ForeverBiSDB.tooltip)
            assert.are.equal(0, toggles)
        end)

        it("toggles each tooltip block and compact mode by name", function()
            local Commands = loadCommands()
            Commands.dispatch("tooltip spec")
            Commands.dispatch("Tooltip SPECS")
            Commands.dispatch("tooltip classes")
            Commands.dispatch("tooltip compact")
            Commands.dispatch("tooltip compact")
            assert.are.same({
                "Forever BiS tooltip, your spec: off",
                "Forever BiS tooltip, your other specs: off",
                "Forever BiS tooltip, other classes: off",
                "Forever BiS tooltip, compact mode: off",
                "Forever BiS tooltip, compact mode: on",
            }, printed)
            assert.are.same({ false, false, false, true }, {
                ForeverBiSDB.tooltipSpec,
                ForeverBiSDB.tooltipSpecs,
                ForeverBiSDB.tooltipClasses,
                ForeverBiSDB.tooltipCompact,
            })
            assert.is_nil(ForeverBiSDB.tooltip)
            assert.are.equal(0, toggles)
        end)

        it("toggles the window for empty and unknown input", function()
            local Commands = loadCommands()
            Commands.dispatch("")
            Commands.dispatch(nil)
            Commands.dispatch("options")
            assert.are.equal(3, toggles)
            assert.are.same({}, printed)
        end)

        it("toggles the window for a tooltip argument it does not know", function()
            local Commands = loadCommands()
            Commands.dispatch("tooltip nonsense")
            assert.are.equal(1, toggles)
            assert.is_nil(ForeverBiSDB.tooltip)
        end)

        it("keeps /bis tooltip view out of the window toggle and the other tooltip settings", function()
            local Commands = loadCommands()
            Commands.dispatch("tooltip view druid")
            assert.are.equal(0, toggles)
            assert.is_nil(ForeverBiSDB.tooltip)
            assert.is_nil(ForeverBiSDB.tooltipSpec)
        end)

        it("sets the tooltip view to a class", function()
            local Commands = loadCommands()
            Commands.dispatch("tooltip view Druid")
            assert.are.equal("druid", ForeverBiSCharDB.tooltipView)
            assert.are.same({ "Forever BiS tooltip view: Druid" }, printed)
        end)

        it("accepts a spec as 'class spec' and as 'class/spec', in any case", function()
            local Commands = loadCommands()
            Commands.dispatch("tooltip view Druid FERAL")
            assert.are.equal("druid/feral", ForeverBiSCharDB.tooltipView)
            Commands.dispatch("tooltip view rogue/combat")
            assert.are.equal("rogue/combat", ForeverBiSCharDB.tooltipView)
            Commands.dispatch("tooltip view DRUID/Feral")
            assert.are.equal("druid/feral", ForeverBiSCharDB.tooltipView)
            assert.are.same({
                "Forever BiS tooltip view: Druid - Feral",
                "Forever BiS tooltip view: Rogue - Combat",
                "Forever BiS tooltip view: Druid - Feral",
            }, printed)
        end)

        it("resets the view with 'auto' and with no argument", function()
            local Commands = loadCommands()
            Commands.dispatch("tooltip view druid feral")
            Commands.dispatch("tooltip view auto")
            assert.is_nil(ForeverBiSCharDB.tooltipView)
            Commands.dispatch("tooltip view druid")
            Commands.dispatch("tooltip view")
            assert.is_nil(ForeverBiSCharDB.tooltipView)
            assert.are.equal("Forever BiS tooltip view: automatic (your class and spec)", printed[2])
            assert.are.equal("Forever BiS tooltip view: automatic (your class and spec)", printed[4])
        end)

        it("lists the classes for an unknown class and changes nothing", function()
            local Commands = loadCommands()
            Commands.dispatch("tooltip view druid")
            printed = {}
            Commands.dispatch("tooltip view jedi")
            assert.are.equal("druid", ForeverBiSCharDB.tooltipView)
            assert.are.equal(1, #printed)
            assert.is_truthy(printed[1]:find("'jedi'", 1, true))
            assert.is_truthy(printed[1]:find("druid, hunter, mage", 1, true))
            assert.are.equal(0, toggles)
        end)

        it("lists the specs of the class for an unknown spec and changes nothing", function()
            local Commands = loadCommands()
            Commands.dispatch("tooltip view druid feral")
            printed = {}
            Commands.dispatch("tooltip view druid combat")
            assert.are.equal("druid/feral", ForeverBiSCharDB.tooltipView)
            assert.are.equal(1, #printed)
            assert.is_truthy(printed[1]:find("'druid combat'", 1, true))
            assert.is_truthy(printed[1]:find("druid/balance, druid/feral", 1, true))
            assert.is_nil(printed[1]:find("rogue", 1, true))
        end)

        it("runs a handler added to the table", function()
            local Commands = loadCommands()
            local received
            Commands.handlers.ping = function(argument)
                received = argument
                return true
            end
            Commands.dispatch("Ping now")
            assert.are.equal("now", received)
            assert.are.equal(0, toggles)
        end)
    end)

    it("registers /bis and /foreverbis", function()
        local Commands = loadCommands()
        Commands.install()
        assert.are.equal("/bis", _G.SLASH_FOREVERBIS1)
        assert.are.equal("/foreverbis", _G.SLASH_FOREVERBIS2)
        assert.are.equal(Commands.dispatch, SlashCmdList["FOREVERBIS"])
    end)

    describe("link", function()
        local function sent()
            local messages = {}
            for _, entry in ipairs(WowStub.chat) do
                table.insert(messages, entry.message)
            end
            return messages
        end

        it("posts the ranked items of a slot", function()
            local Commands = loadCommands()
            Commands.dispatch("link head")
            local messages = sent()
            assert.is_true(#messages >= 1)
            assert.are.equal("Head BiS: 1. ", messages[1]:sub(1, 13))
            assert.is_truthy(messages[1]:find("|Hitem:", 1, true))
            assert.are.equal(0, toggles)
        end)

        it("accepts a slot name with several words, in any case", function()
            local Commands = loadCommands()
            Commands.dispatch("link Main Hand")
            assert.is_true(#sent() >= 1)
            for _, message in ipairs(sent()) do
                assert.is_truthy(message:find(" BiS: ", 1, true))
            end
        end)

        it("posts one top item per slot, split under the chat limit", function()
            local Commands = loadCommands()
            Commands.dispatch("link")
            local messages = sent()
            assert.is_true(#messages > 1)
            for _, message in ipairs(messages) do
                assert.is_true(#message < 255, #message)
                assert.is_truthy(message:find("BiS: ", 1, true))
            end
            assert.is_truthy(messages[1]:find("Head: ", 1, true))
        end)

        it("posts to the party, the raid or say depending on the group", function()
            local Commands = loadCommands()
            local channels = {}
            for _, group in ipairs({ "solo", "party", "raid" }) do
                WowStub.chat = {}
                WowStub.group = group ~= "solo" and group or nil
                Commands.dispatch("link head")
                channels[#channels + 1] = WowStub.chat[1].channel
            end
            assert.are.same({ "SAY", "PARTY", "RAID" }, channels)
        end)

        it("echoes an unknown slot name as the player typed it", function()
            local Commands = loadCommands()
            Commands.dispatch("link Tabard")
            assert.are.equal(0, #WowStub.chat)
            assert.is_truthy(printed[1]:find("Unknown slot 'Tabard'", 1, true))
        end)

        it("prints the valid slots for an unknown slot name and sends nothing", function()
            local Commands = loadCommands()
            Commands.dispatch("link tabard")
            assert.are.equal(0, #WowStub.chat)
            assert.is_truthy(printed[1]:find("Unknown slot 'tabard'", 1, true))
            assert.is_truthy(printed[1]:find("Head", 1, true))
        end)

        it("says so when no list is loaded", function()
            local Commands = loadCommands()
            _G.ForeverBiSData, _G.ForeverBiSLists = nil, nil
            Commands.dispatch("link")
            assert.are.equal(0, #WowStub.chat)
            assert.is_truthy(printed[1]:find("No BiS list", 1, true))
        end)
    end)
end)
