-- The "Use in tooltips" toggle in the selector row: it pins the route the window shows as the item tooltip view.

local realPrint = print
local printed, savedTalents

local function toggle()
    return _G.ForeverBiSTooltipViewButton
end

local function open()
    WowStub.ns.openWindow()
end

local function pick(dropdown, text)
    for _, entry in ipairs(dropdown.getItems()) do
        if entry.text == text then
            entry.func()
            return
        end
    end
    error("no entry " .. text)
end

local function load(db)
    WowStub.load(db or { class = "rogue", build = "/combat", routeChosen = true })
    open()
end

describe("Use in tooltips toggle", function()
    before_each(function()
        printed = {}
        savedTalents = _G.GetTalentTabInfo
        _G.print = function(...)
            table.insert(printed, table.concat({ ... }, " "))
        end
    end)

    after_each(function()
        _G.print = realPrint
        _G.GetTalentTabInfo = savedTalents
    end)

    it("sits in the window, labeled and skinned as a button", function()
        load()
        assert.is_not_nil(toggle())
        assert.are.equal("Use in tooltips", toggle():GetText())
        assert.is_not_nil(toggle().skin)
    end)

    it("is checked only while the tooltip view is the route the window shows", function()
        load()
        assert.is_false(toggle().skin.active)
        WowStub.ns.Settings.setTooltipView("rogue/combat")
        WowStub.ns.requestRender()
        assert.is_true(toggle().skin.active)
        WowStub.ns.Settings.setTooltipView("rogue/subtlety")
        WowStub.ns.requestRender()
        assert.is_false(toggle().skin.active)
        WowStub.ns.Settings.setTooltipView("rogue")
        WowStub.ns.requestRender()
        assert.is_false(toggle().skin.active)
    end)

    it("saves the shown route when unchecked and prints what the command prints", function()
        load()
        WowStub.fire(toggle(), "OnClick")
        assert.are.equal("rogue/combat", ForeverBiSCharDB.tooltipView)
        assert.are.same({ "Forever BiS tooltip view: Rogue - Combat" }, printed)
        assert.is_true(toggle().skin.active)
    end)

    it("goes back to automatic when checked and prints it", function()
        load()
        WowStub.fire(toggle(), "OnClick")
        printed = {}
        WowStub.fire(toggle(), "OnClick")
        assert.is_nil(ForeverBiSCharDB.tooltipView)
        assert.are.same({ "Forever BiS tooltip view: automatic (your class and spec)" }, printed)
        assert.is_false(toggle().skin.active)
    end)

    it("explains itself on hover with the current view", function()
        load()
        WowStub.fire(toggle(), "OnEnter")
        local tip = WowStub.tooltip
        assert.are.equal(toggle(), tip.owner)
        assert.are.equal("Item tooltips show BiS ranks for this class and spec instead of yours.", tip.title)
        assert.are.same({ "Now: automatic (your class and spec)" }, tip.lines)
        WowStub.fire(toggle(), "OnLeave")
        WowStub.ns.Settings.setTooltipView("druid/feral")
        WowStub.fire(toggle(), "OnEnter")
        assert.are.same({ "Now: Druid - Feral" }, WowStub.tooltip.lines)
    end)

    it("follows class, spec and bracket changes in the window", function()
        load()
        WowStub.fire(toggle(), "OnClick")
        assert.is_true(toggle().skin.active)
        pick(ForeverBiSSpecDropDown, "Subtlety")
        assert.is_false(toggle().skin.active)
        pick(ForeverBiSSpecDropDown, "Combat")
        assert.is_true(toggle().skin.active)
        pick(ForeverBiSBracketDropDown, "Level 20")
        assert.is_true(toggle().skin.active)
        pick(ForeverBiSClassDropDown, "Priest")
        assert.is_false(toggle().skin.active)
    end)

    it("follows /bis tooltip view while the window is open", function()
        load()
        WowStub.ns.Commands.dispatch("tooltip view rogue combat")
        assert.is_true(toggle().skin.active)
        WowStub.ns.Commands.dispatch("tooltip view auto")
        assert.is_false(toggle().skin.active)
    end)

    it("pins the route of the inspected player", function()
        WowStub.load({ class = "rogue", build = "/combat", routeChosen = true })
        WowStub.units.target = { class = "Druid", token = "DRUID", level = 40, name = "Bear", equipped = {} }
        _G.GetTalentTabInfo = function(tab, isInspect)
            return tab, "Tree " .. tab, "", "icon" .. tab, (isInspect and ({ 0, 31, 0 })[tab]) or 0
        end
        WowStub.ns.Selectors.inspect({
            unit = "target",
            name = "Bear",
            classToken = "DRUID",
            level = 40,
            route = "druid/feral",
        })
        open()
        assert.is_false(toggle().skin.active)
        WowStub.fire(toggle(), "OnClick")
        assert.are.equal("druid/feral", ForeverBiSCharDB.tooltipView)
        assert.are.same({ "Forever BiS tooltip view: Druid - Feral" }, printed)
        assert.is_true(toggle().skin.active)
    end)
end)
