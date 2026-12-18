-- Mouse Icon Profile Builder - built-in icon library.
-- Files under media\raton come from IconosRaton ("Mouse Button Icons") by Nico / TheVoltor, MIT License (see LICENSE).
-- Files under media\generic were drawn for this addon in the same style.
-- Side views are drawn tip-up: the upper button is the front one.
local _, ns = ...
local R = ns.MEDIA .. "raton\\"
local G = ns.MEDIA .. "generic\\"
local add = ns.MIB.RegisterIcon

-- Generic (buttons every mouse has, plus wheel tilt)
local GEN = "Generic"
add("generic:left", G .. "left", "Left click", GEN)
add("generic:right", G .. "right", "Right click", GEN)
add("generic:middle", R .. "boton3", "Middle click (wheel)", GEN)
add("generic:wheelup", R .. "ruedaarriba", "Wheel up", GEN)
add("generic:wheeldown", R .. "ruedaabajo", "Wheel down", GEN)
add("generic:tiltleft", G .. "tiltleft", "Wheel tilt left", GEN)
add("generic:tiltright", G .. "tiltright", "Wheel tilt right", GEN)
add("generic:back", R .. "boton4", "Side button - back (rear)", GEN)
add("generic:forward", R .. "boton5", "Side button - forward (front)", GEN)

-- Mouse models from IconosRaton
local MODELS = {
	{ "g502", "Logitech G502" },
	{ "deathadder", "Razer DeathAdder V2 X" },
	{ "naga", "Razer Naga V2 Pro" },
}
for _, m in ipairs(MODELS) do
	local s, grp = "-" .. m[1], m[2]
	add(m[1] .. ":middle", R .. "boton3" .. s, "Middle click (wheel)", grp)
	add(m[1] .. ":wheelup", R .. "ruedaarriba" .. s, "Wheel up", grp)
	add(m[1] .. ":wheeldown", R .. "ruedaabajo" .. s, "Wheel down", grp)
	add(m[1] .. ":back", R .. "boton4" .. s, "Side button - back (rear)", grp)
	add(m[1] .. ":forward", R .. "boton5" .. s, "Side button - forward (front)", grp)
end
add("g502:g6", R .. "g6", "G6 sniper button", "Logitech G502")
add("g502:g7", R .. "g7", "G7 (beside left click, rear)", "Logitech G502")
add("g502:g8", R .. "g8", "G8 (beside left click, front)", "Logitech G502")
add("deathadder:edgefront", R .. "deathadder-e1", "Left click edge - front", "Razer DeathAdder V2 X")
add("deathadder:edgerear", R .. "deathadder-e2", "Left click edge - rear", "Razer DeathAdder V2 X")
add("naga:t1", R .. "naga-t1", "T1 (behind wheel, front)", "Razer Naga V2 Pro")
add("naga:t2", R .. "naga-t2", "T2 (behind wheel, rear)", "Razer Naga V2 Pro")

-- MMO side plates, numbered left to right, front row first
for i = 1, 6 do
	add("mmo6:" .. i, G .. "mmo6-" .. i, "6-button side grid - button " .. i, "MMO side grid (6)")
end
for i = 1, 12 do
	add("mmo12:" .. i, G .. "mmo12-" .. i, "12-button side grid - button " .. i, "MMO side grid (12)")
end
