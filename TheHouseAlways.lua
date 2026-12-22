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

local PESCIA_KEY = 'j_thehousealways_pescia'

local function is_pescia(card)
    return card
        and card.config
        and card.config.center
        and card.config.center.key == PESCIA_KEY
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

    -- Never duplicate consumables that are being used normally.
    if card_type == 'consumable' then
        if original._pescia_consumable_used then
            return
        end
    end

    if original._pescia_replacement_created then
        return
    end

    original._pescia_replacement_created = true

    local replacement = copy_card(original, nil)

    G.E_MANAGER:add_event(Event({
        trigger = 'after',
        delay = 0,

        func = function()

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

local old_use_consumeable = Card.use_consumeable

function Card:use_consumeable(...)
    self._pescia_consumable_used = true
    return old_use_consumeable(self, ...)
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
-----------------------------------------------------------------------------------------------------------
SMODS.Joker {
	key = 'empty_card',
	loc_txt = {
		name = '',
		text = {
			""
		}
	},
	blueprint_compat = false,
	perishable_compat = true,
	eternal_compat = true,
	rarity = 1,
	atlas = 'TheHouseAlways',
	pos = { x = 0, y = 0 },
	cost = -5,
    set_ability = function(self, card, initial, delay_sprites)
        card:set_edition({negative = true}, true)
    end,
    in_pool = function(self, args)
        local ghost = SMODS.find_card('j_invisible')
        local stencil = SMODS.find_card('j_stencil')
        local eligible = (#ghost > 0) or (#stencil > 0)
        return eligible

    end,
    calculate = function(self, card, context)
	end
}