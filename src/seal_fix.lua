if type(Card) ~= "table" or type(Card.calculate_seal) ~= "function" then return { enabled = false } end
if lovely_seal_fix_installed then return { enabled = true } end
lovely_seal_fix_installed = true

local old_calculate_seal = Card.calculate_seal

Card.calculate_seal = function(self, context)
    local a, b = old_calculate_seal(self, context)
    if a or b then return a, b end
    if self.seal ~= "Purple" then return a, b end
    if not (context and context.discard and context.other_card == self) then return a, b end
    if not (G.consumeables and G.consumeables.config) then return a, b end

    local limit = G.consumeables.config.card_limit or 0
    local used = #(G.consumeables.cards or {})
    if used >= limit then return a, b end
    if (G.GAME.consumeable_buffer or 0) > 0 then G.GAME.consumeable_buffer = 0 end

    G.GAME.consumeable_buffer = (G.GAME.consumeable_buffer or 0) + 1
    G.E_MANAGER:add_event(Event({
        trigger = "before",
        delay = 0.0,
        func = function()
            local card = create_card("Tarot", G.consumeables, nil, nil, nil, nil, nil, "lovely_seal_fix")
            card:add_to_deck()
            G.consumeables:emplace(card)
            G.GAME.consumeable_buffer = 0
            return true
        end,
    }))
    card_eval_status_text(self, "extra", nil, nil, nil, { message = localize("k_plus_tarot"), colour = G.C.PURPLE })
    return nil, true
end

return { enabled = true }
