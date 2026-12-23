return {dict={
    partner_pikachu={
        text={
            {text="+",colour=G.C.MULT},{ref_table="card.joker_display_values",ref_value="bonus",colour=G.C.MULT},
            {text=" "},{border_nodes={{text="X"},{ref_table="card.joker_display_values",ref_value="factor",retrigger_type="exp"}},border_colour=G.C.MULT}
        },
        text_config={colour=G.C.WHITE},
        calc_function=function(card)
            local e=card.ability.extra
            card.joker_display_values.bonus=card.config.center.partner_cash()
            card.joker_display_values.factor=1+e.boosts/10
        end
    },
    partner_eevee={
        text={
            {ref_table="card.joker_display_values",ref_value="chips",colour=G.C.CHIPS},
            {text="+",colour=G.C.MULT},{ref_table="card.joker_display_values",ref_value="bonus",colour=G.C.MULT},
            {text="  "},{ref_table="card.joker_display_values",ref_value="moves",colour=G.C.ATTENTION},{text="/8"}
        },
        calc_function=function(card)
            local d=card.joker_display_values
            local m=card.ability.extra.moves
            d.moves=#m
            d.chips=(#m<8 and m:find("1")) and "+100 " or ""
            d.bonus=card.config.center.partner_team(card) + ((#m<8 and m:find("3")) and 15 or 0)
        end
    }
}}
