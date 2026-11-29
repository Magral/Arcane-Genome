package.path="./?.lua;./?/init.lua;"..package.path
local choice=require "game.choice_screen"
local l=choice.layout(720,1280)
assert(#l.cards==3 and l.cards[1].w>0 and l.cards[3].x>l.cards[2].x)
assert(choice.card_at(l,l.cards[2].x,l.cards[2].y,3)==2)
assert(choice.card_at(l,0,0,3)==nil)
local wrapped=choice.wrap("Генетическая мутация\nУвеличивает урон огнём на 18 процентов",16,5)
assert(wrapped:find("\n") and #wrapped>0)
local narrow=choice.layout(360,740)
assert(narrow.cards[1].w>0 and narrow.cards[3].x+narrow.cards[3].w*0.5<=360)
print("Адаптивные карточки выбора Arcane Genome: OK")
