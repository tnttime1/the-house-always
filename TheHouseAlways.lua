--Creates an atlas for cards to use
SMODS.Atlas {
	-- Key for code to find it with
	key = "TheHouseAlways",
	-- The name of the file, for the code to pull the atlas from
	path = "TheHouseAlways.png",
	-- Width of each sprite in 1x size
	px = 71,
	-- Height of each sprite in 1x size
	py = 95
}
-----------------------------------------------------------------------------------------------------------

SMODS.Joker {
	-- How the code refers to the joker.
	key = 'joker2',
	-- loc_txt is the actual name and description that show in-game for the card.
	loc_txt = {
		name = 'Joker 2',
		text = {
			--[[
			The #1# is a variable that's stored in config, and is put into loc_vars.
			The {C:} is a color modifier, and uses the color "mult" for the "+#1# " part, and then the empty {} is to reset all formatting, so that Mult remains uncolored.
				There's {X:}, which sets the background, usually used for XMult.
				There's {s:}, which is scale, and multiplies the text size by the value, like 0.8
				There's one more, {V:1}, but is more advanced, and is used in Castle and Ancient Jokers. It allows for a variable to dynamically change the color. You can find an example in the Castle joker if needed.
				Multiple variables can be used in one space, as long as you separate them with a comma. {C:attention, X:chips, s:1.3} would be the yellow attention color, with a blue chips-colored background,, and 1.3 times the scale of other text.
				You can find the vanilla joker descriptions and names as well as several other things in the localization files.
				]]
			"{C:mult}+#1# {} Mult"
		}
	},
	--[[
		Config sets all the variables for your card, you want to put all numbers here.
		This is really useful for scaling numbers, but should be done with static numbers -
		If you want to change the static value, you'd only change this number, instead
		of going through all your code to change each instance individually.
		]]
	config = { extra = { mult = 4 } },
	-- loc_vars gives your loc_txt variables to work with, in the format of #n#, n being the variable in order.
	-- #1# is the first variable in vars, #2# the second, #3# the third, and so on.
	-- It's also where you'd add to the info_queue, which is where things like the negative tooltip are.
	loc_vars = function(self, info_queue, card)
		return { vars = { card.ability.extra.mult } }
	end,
	-- Sets rarity. 1 common, 2 uncommon, 3 rare, 4 legendary.
	rarity = 1,
	-- Which atlas key to pull from.
	atlas = 'TheHouseAlways',
	-- This card's position on the atlas, starting at {x=0,y=0} for the very top left.
	pos = { x = 0, y = 0 },
	-- Cost of card in shop.
	cost = 2,
	-- The functioning part of the joker, looks at context to decide what step of scoring the game is on, and then gives a 'return' value if something activates.
	calculate = function(self, card, context)
		-- Tests if context.joker_main == true.
		-- joker_main is a SMODS specific thing, and is where the effects of jokers that just give +stuff in the joker area area triggered, like Joker giving +Mult, Cavendish giving XMult, and Bull giving +Chips.
		if context.joker_main then
			-- Tells the joker what to do. In this case, it pulls the value of mult from the config, and tells the joker to use that variable as the "mult".
			return {
				mult = card.ability.extra.mult,
			}
		end
	end
}
-----------------------------------------------------------------------------------------------------------


SMODS.Joker {
	key = 'morigold_moon',
	loc_txt = {
		name = 'Morigold Moon',
		text = {
			"Retrigger all",
			"{C:attention}triggered{} lucky cards"
		}
	},
	config = { extra = { repetitions = 1 } },
	blueprint_compat = true,
	perishable_compat = true,
	eternal_compat = true,
	rarity = 2,
	atlas = 'TheHouseAlways',
	pos = { x = 4, y = 0 },
	cost = 6,
    calculate = function(self, card, context)
        if context.main_scoring then
            return {
                morigold_moon = true
            }
        end
	end
}
-----------------------------------------------------------------------------------------------------------


TheHouseAlways = TheHouseAlways or {}

local PEScia_KEY = 'j_thehousealways_pescia'

local function is_pescia(card)
    return card
        and card.config
        and card.config.center
        and card.config.center.key == PEScia_KEY
end

local function has_pescia()
    if not G or not G.jokers or not G.jokers.cards then
        return false
    end

    for _, joker in ipairs(G.jokers.cards) do
        if is_pescia(joker) then
            return true
        end
    end

    return false
end

local function get_card_type(card)
    if not card or not card.config or not card.config.center then
        return nil
    end

    if card.playing_card then
        return 'playing'
    end

    local set = card.config.center.set
    local area_type = card.area
        and card.area.config
        and card.area.config.type

    if set == 'Default' then
        return 'playing'
    elseif set == 'Joker' or area_type == 'joker' then
        return 'joker'
    elseif area_type == 'consumeable'
        or area_type == 'consumable'
        or set == 'Tarot'
        or set == 'Planet'
        or set == 'Spectral'
    then
        return 'consumable'
    end

    return nil
end

local function card_is_still_in_area(card, area)
    if not area or not area.cards then
        return false
    end

    for _, other_card in ipairs(area.cards) do
        if other_card == card then
            return true
        end
    end

    return false
end

local function create_replacement(original, original_area, card_type)

    local replacement = copy_card(original, nil)

    G.E_MANAGER:add_event(Event({
        trigger = 'after',
        delay = 0,

        func = function()

            -- Wait for genuine removal.
            if card_is_still_in_area(original, original_area) then
                return false
            end

            if card_type == 'playing' then

                G.playing_card = (G.playing_card or 0) + 1

                replacement.playing_card = G.playing_card

                G.playing_cards = G.playing_cards or {}

                replacement:add_to_deck()

                G.deck.config.card_limit =
                    G.deck.config.card_limit + 1

                table.insert(G.playing_cards, replacement)

                G.hand:emplace(replacement)

            elseif card_type == 'joker' then

                replacement:add_to_deck()
                G.jokers:emplace(replacement)

            elseif card_type == 'consumable' then

                replacement:add_to_deck()
                G.consumeables:emplace(replacement)

            end

            replacement:start_materialize()

            return true
        end
    }))
end

local function pescia_calculate(card, context)

    if not context.dont_destroy_event then
        return
    end

    local destroyed_card = context.dont_destroy_card

    if not destroyed_card or destroyed_card == card then
        return
    end

    if is_pescia(destroyed_card) then
        return
    end

    local card_type = get_card_type(destroyed_card)

    if not card_type then
        return
    end

    create_replacement(
        destroyed_card,
        destroyed_card.area,
        card_type
    )
end

SMODS.Joker {
	key = 'pescia',
	loc_txt = {
		name = 'Pescia',
		text = {
			"NO MORE {X:mult,C:000000}DESTRUCTION!{}"
		}
	},
	blueprint_compat = true,
	perishable_compat = true,
	eternal_compat = true,
	rarity = 3,
	atlas = 'TheHouseAlways',
	pos = { x = 3, y = 0 },
	-- soul_pos = { x = 4, y = 1 },
	cost = 10,
    calculate = function(self, card, context)
		pescia_calculate(card, context)
	end
}

function TheHouseAlways.broadcast_destruction(card)

    if not has_pescia() then
        return
    end

    if not card or is_pescia(card) then
        return
    end

    if card._pescia_broadcasted then
        return
    end

    card._pescia_broadcasted = true

    local jokers = {}

    for _, joker in ipairs(G.jokers.cards) do
        jokers[#jokers + 1] = joker
    end

    for _, joker in ipairs(jokers) do

        local context = {
            dont_destroy_event = true,
            dont_destroy_card = card
        }

        joker:calculate_joker(context)

    end
end

local old_can_sell_card = Card.can_sell_card

function Card:can_sell_card(context)

    if has_pescia() and not is_pescia(self) then
        return false
    end

    return old_can_sell_card(self, context)
end
