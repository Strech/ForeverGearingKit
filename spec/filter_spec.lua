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
