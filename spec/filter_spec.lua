local ns = {}
loadfile("Filter.lua")("ForeverGearingKit", ns)
local Filter = ns.Filter

local function item(name, stats, itemLevel)
	return { name = name, stats = stats, itemLevel = itemLevel or 60 }
end

local function names(items)
	local list = {}
	for i, it in ipairs(items) do list[i] = it.name end
	return list
end

describe("Filter.select", function()
	local items = {
		item("Agile", { ITEM_MOD_AGILITY_SHORT = 12 }),
		item("Weak", { ITEM_MOD_AGILITY_SHORT = 1 }),
		item("Strong", { ITEM_MOD_STRENGTH_SHORT = 20 }),
		item("Text", { ITEM_MOD_AGILITY_SHORT = "8" }),
	}

	context("when stat is required with min", function()
		local stats = { { key = "ITEM_MOD_AGILITY_SHORT", min = 1, required = true }, {}, {} }

		it("drops items without the stat", function()
			assert.are.same({ "Agile", "Text", "Weak" }, names(Filter.select(items, stats)))
		end)
	end)

	context("when stat is required without min", function()
		local stats = { { key = "ITEM_MOD_AGILITY_SHORT", required = true }, {}, {} }

		it("treats min as 1", function()
			assert.are.same({ "Agile", "Text", "Weak" }, names(Filter.select(items, stats)))
		end)
	end)

	context("when stat is required with higher min", function()
		local stats = { { key = "ITEM_MOD_AGILITY_SHORT", min = 10, required = true }, {}, {} }

		it("drops items below min", function()
			assert.are.same({ "Agile" }, names(Filter.select(items, stats)))
		end)
	end)

	context("when stat is optional", function()
		local stats = { { key = "ITEM_MOD_AGILITY_SHORT", min = 1 }, {}, {} }

		it("keeps all items ranked by the stat", function()
			assert.are.same({ "Agile", "Text", "Weak", "Strong" }, names(Filter.select(items, stats)))
		end)
	end)

	context("when rows have different weights", function()
		local stats = {
			{ key = "ITEM_MOD_SPELL_HEALING_DONE" },
			{ key = "ITEM_MOD_INTELLECT_SHORT" },
			{},
		}
		local healing = {
			item("Mantle", { ITEM_MOD_SPELL_HEALING_DONE = 26, ITEM_MOD_INTELLECT_SHORT = 11 }),
			item("Living", { ITEM_MOD_SPELL_HEALING_DONE = 31 }),
		}

		it("ranks first row highest", function()
			assert.are.same({ "Living", "Mantle" }, names(Filter.select(healing, stats)))
		end)
	end)

	context("when all stats is required", function()
		local stats = { { key = Filter.ALL_STATS, required = true }, {}, {} }
		local all = function(value)
			return {
				ITEM_MOD_STRENGTH_SHORT = value, ITEM_MOD_AGILITY_SHORT = value, ITEM_MOD_STAMINA_SHORT = value,
				ITEM_MOD_INTELLECT_SHORT = value, ITEM_MOD_SPIRIT_SHORT = value,
			}
		end
		local enchants = {
			item("Stamina", { ITEM_MOD_STAMINA_SHORT = 9 }),
			item("Minor Stats", all(1)),
			item("Greater Stats", all(4)),
		}

		it("keeps only items with every primary stat ranked by the lowest", function()
			assert.are.same({ "Greater Stats", "Minor Stats" }, names(Filter.select(enchants, stats)))
		end)
	end)
end)

describe("Filter.level", function()
	it("uses required level when known", function()
		assert.are.equal(52, Filter.level(52, 57))
	end)

	it("estimates from item level without requirement", function()
		assert.are.equal(56, Filter.level(0, 61))
	end)

	it("caps estimate at max level", function()
		assert.are.equal(60, Filter.level(0, 76))
	end)

	it("never goes below zero", function()
		assert.are.equal(0, Filter.level(0, 3))
	end)
end)

describe("Filter.group", function()
	local order = {
		{ "Stamina", "ITEM_MOD_STAMINA_SHORT", "Sta", "Attributes" },
		{ "Healing", "ITEM_MOD_SPELL_HEALING_DONE", "Heal", "Spell" },
		{ "Armor", "RESISTANCE0_NAME", "Armor", "Defense" },
		{ "Fire Resistance", "RESISTANCE2_NAME", "FR", "Resistances" },
	}

	local function rows(list)
		local result = {}
		for i, row in ipairs(list) do result[i] = row.header and ("# " .. row.header) or row.name end
		return result
	end

	it("puts each enchant under the group of its first stat", function()
		local list = Filter.group({
			item("Fire", { RESISTANCE2_NAME = 15 }),
			item("Heal", { ITEM_MOD_SPELL_HEALING_DONE = 24 }),
			item("Sta and Armor", { RESISTANCE0_NAME = 8, ITEM_MOD_STAMINA_SHORT = 1 }),
		}, order)
		assert.are.same({ "# Attributes", "Sta and Armor", "# Spell", "Heal", "# Resistances", "Fire" }, rows(list))
	end)

	it("keeps order within a group", function()
		local list = Filter.group({ item("Big", { ITEM_MOD_STAMINA_SHORT = 9 }), item("Small", { ITEM_MOD_STAMINA_SHORT = 3 }) }, order)
		assert.are.same({ "# Attributes", "Big", "Small" }, rows(list))
	end)

	it("puts health under Defense and mana under Spell", function()
		local list = Filter.group({ item("Mana", { ITEM_MOD_MANA = 150 }), item("Health", { ITEM_MOD_HEALTH = 100 }) }, order)
		assert.are.same({ "# Spell", "Mana", "# Defense", "Health" }, rows(list))
	end)

	it("puts enchants without stats under Special last", function()
		local list = Filter.group({ item("Crusader", {}), item("Fire", { RESISTANCE2_NAME = 15 }) }, order)
		assert.are.same({ "# Resistances", "Fire", "# Special", "Crusader" }, rows(list))
	end)
end)

describe("Filter.relicUsable", function()
	it("lets only paladins use librams", function()
		assert.is_true(Filter.relicUsable(2, 4, 7))
		assert.is_false(Filter.relicUsable(11, 4, 7))
	end)

	it("lets only druids use idols", function()
		assert.is_true(Filter.relicUsable(11, 4, 8))
		assert.is_false(Filter.relicUsable(2, 4, 8))
	end)

	it("lets only shamans use totems", function()
		assert.is_true(Filter.relicUsable(7, 4, 9))
		assert.is_false(Filter.relicUsable(11, 4, 9))
	end)

	it("passes anything that is not a relic", function()
		assert.is_true(Filter.relicUsable(11, 4, 2))
		assert.is_true(Filter.relicUsable(11, 2, 7))
	end)
end)

describe("Filter.gains", function()
	local function mark(diff) return "[" .. diff .. "]" end

	it("marks each number that changed with its gain", function()
		assert.are.equal("Increases Attack Power by 290 [+10].",
			Filter.gains("Increases Attack Power by 280.", "Increases Attack Power by 290.", mark))
	end)

	it("keeps decimals of the planned number", function()
		assert.are.equal("Crit 3.2% [+0.5%]", Filter.gains("Crit 2.7%", "Crit 3.2%", mark))
	end)

	it("leaves unchanged numbers and color codes alone", function()
		assert.are.equal("|cffffffffMana|r 196 [-4] per 5 sec",
			Filter.gains("|cffffffffMana|r 200 per 5 sec", "|cffffffffMana|r 196 per 5 sec", mark))
	end)

	it("reads grouped thousands as one number", function()
		assert.are.equal("Mana 1,450 [+50]", Filter.gains("Mana 1,400", "Mana 1,450", mark))
	end)
end)

describe("Filter.specSet", function()
	it("finds the set linked to a spec", function()
		local sets = { { name = "Raid" }, { name = "Tank", spec = 2 }, { name = "Heal", spec = 1 } }
		assert.are.equal(3, Filter.specSet(sets, 1))
		assert.are.equal(2, Filter.specSet(sets, 2))
	end)

	it("returns nothing when no set is linked", function()
		assert.is_nil(Filter.specSet({ { name = "Default" } }, 1))
	end)
end)

describe("Filter.linkSpec", function()
	it("moves the link to the given set", function()
		local sets = { { name = "Raid", spec = 1 }, { name = "Tank", spec = 2 }, { name = "Heal" } }
		Filter.linkSpec(sets, 3, 1, true)
		assert.is_nil(sets[1].spec)
		assert.are.equal(2, sets[2].spec)
		assert.are.equal(1, sets[3].spec)
	end)

	it("unlinks the given set", function()
		local sets = { { name = "Raid", spec = 1 }, { name = "Tank", spec = 2 } }
		Filter.linkSpec(sets, 1, 1, false)
		assert.is_nil(sets[1].spec)
		assert.are.equal(2, sets[2].spec)
	end)
end)

describe("Filter.pvpVendors", function()
	it("counts vendors of PvP items as PvP", function()
		assert.are.same({ pvp = true }, Filter.pvpVendors({ pvp = true, vendor = true }))
	end)

	it("keeps vendors of other items", function()
		assert.are.same({ vendor = true, quest = true }, Filter.pvpVendors({ vendor = true, quest = true }))
	end)
end)

describe("Filter.altIndex", function()
	it("replaces the alternative at the given rank", function()
		assert.are.equal(1, Filter.altIndex({ 100, 200 }, 2, 2))
		assert.are.equal(2, Filter.altIndex({ 100, 200 }, 3, 2))
	end)

	it("fills the given rank when empty", function()
		assert.are.equal(2, Filter.altIndex({ 100 }, 3, 2))
	end)

	it("takes the first empty position without a rank", function()
		assert.are.equal(1, Filter.altIndex({ [2] = 200 }, nil, 2))
	end)

	it("returns nothing when full and no rank is given", function()
		assert.is_nil(Filter.altIndex({ 100, 200 }, nil, 2))
	end)
end)

describe("Filter.fits", function()
	local offHand = { id = 17, locs = { INVTYPE_WEAPON = true, INVTYPE_WEAPONOFFHAND = true, INVTYPE_SHIELD = true, INVTYPE_HOLDABLE = true } }
	local mainHand = { id = 16, locs = { INVTYPE_WEAPON = true, INVTYPE_2HWEAPON = true, INVTYPE_WEAPONMAINHAND = true } }

	it("keeps one-hand weapons out of the off hand without dual wield", function()
		assert.is_false(Filter.fits(offHand, "INVTYPE_WEAPON", false))
		assert.is_true(Filter.fits(offHand, "INVTYPE_HOLDABLE", false))
	end)

	it("allows one-hand weapons in the off hand with dual wield", function()
		assert.is_true(Filter.fits(offHand, "INVTYPE_WEAPON", true))
	end)

	it("allows one-hand weapons in the main hand without dual wield", function()
		assert.is_true(Filter.fits(mainHand, "INVTYPE_WEAPON", false))
	end)

	it("rejects items of other slots", function()
		assert.is_false(Filter.fits(mainHand, "INVTYPE_SHIELD", true))
	end)
end)

describe("Filter.setCounts", function()
	local sets = { [100] = 1, [101] = 1, [200] = 2 }
	local function setOf(id) return sets[id] end

	it("counts pieces of each set", function()
		assert.are.same({ [1] = 2, [2] = 1 }, Filter.setCounts({ [1] = 100, [3] = 101, [5] = 200, [7] = 300 }, setOf))
	end)

	it("returns nothing without set pieces", function()
		assert.are.same({}, Filter.setCounts({ [1] = 300 }, setOf))
	end)
end)

describe("Filter.formatPattern", function()
	it("matches a set name line", function()
		assert.are.same({ "Vestments of Prophecy", "3", "8" }, { ("Vestments of Prophecy (3/8)"):match(Filter.formatPattern("%s (%d/%d)")) })
	end)

	it("matches an inactive set bonus line", function()
		assert.are.same({ "4", "Increases healing." }, { ("(4) Set: Increases healing."):match(Filter.formatPattern("(%d) Set: %s")) })
	end)
end)

describe("Filter.bestQuality", function()
	it("takes the best quality of the pieces", function()
		local qualities = { [100] = 3, [101] = 4, [102] = 2 }
		assert.are.equal(4, Filter.bestQuality({ 100, 101, 102 }, function(id) return qualities[id] end))
	end)

	it("ignores pieces without quality", function()
		assert.are.equal(3, Filter.bestQuality({ 100, 101 }, function(id) return id == 100 and 3 or nil end))
	end)
end)

describe("Filter.setChange", function()
	it("subtracts worn bonuses from planned ones", function()
		local planned = { { value = 8, quality = 4 }, { value = 5, quality = 3 } }
		local worn = { { value = 5, quality = 3 } }
		assert.are.same({ 8, 4 }, { Filter.setChange(planned, worn) })
	end)

	it("counts a lost bonus as negative", function()
		assert.are.same({ -5, 3 }, { Filter.setChange(nil, { { value = 5, quality = 3 } }) })
	end)

	it("returns zero without bonuses", function()
		assert.are.same({ 0 }, { Filter.setChange(nil, nil) })
	end)
end)
