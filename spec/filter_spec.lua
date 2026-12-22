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
