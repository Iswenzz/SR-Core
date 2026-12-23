// The wheel that opens a case, for sr_shop.menu and for those who watch on the HUD, sr_hud.menu. Each defines SHOP_VIEW,
// SHOP_ENDED and SHOP_TIME, the milliseconds since the click, then includes sr_wheel_items.inc in its menu.
#define SHOP_TURN				min(1, max(0, (SHOP_TIME - 2100) / 6000.0))
// Never two brackets after a function, int((...: the menu compiler drops the second one.
// The tiles that went by. case_roll.wav has a click where this passes each whole number: change both or none.
#define SHOP_PASSED				(60.65695 - 51.252855 / (sin(12.400402 - 14.372667 / (SHOP_TURN + 1.941547)) + 1.804254))
// The tile under the marker, with its fraction. sr_roll_stop is where the last one stops, which moves no click.
#define SHOP_POSITION \
	(3 + min(41, SHOP_PASSED) + dvarFloat("sr_roll_stop") * max(0, SHOP_PASSED - 41))

// sr_roll_<n> is the picture of a tile, _r its plate: 0 to 4 by rarity, 5 more for a character, whose picture is tall
#define SHOP_PLATE(poffset)		dvarString("sr_roll_" + int(0 + SHOP_POSITION + poffset) + "_r")
#define SHOP_KIND(poffset)		dvarInt("sr_roll_" + int(0 + SHOP_POSITION + poffset) + "_r")
#define SHOP_WHEEL_PART(poffset, pcolor, px, py, pw, ph, ppitch, pmaterial, pvisible) \
	itemDef \
	{ \
		rect			0 py pw ph ITEMS_ALIGN \
		exp				rect X(320 + px + poffset * ppitch - ((10000 * SHOP_POSITION) % 10000) * ppitch / 10000) \
		style			WINDOW_STYLE_SHADER \
		background		"inv_rarity0" \
		exp				material(pmaterial) \
		forecolor		pcolor \
		SHOP_VIEW("roll") \
		visible			when(SHOP_TIME >= 2000 && pvisible) \
		decoration \
	}
#define SHOP_PICTURE(poffset)	"inv_" + dvarString("sr_roll_" + int(0 + SHOP_POSITION + poffset))
#define SHOP_TILE(poffset, pcolor) \
	SHOP_WHEEL_PART(poffset, pcolor, 0, 150.8, 151.11, 108.4, 151.11, "inv_wheel" + SHOP_PLATE(poffset), 1) \
	SHOP_WHEEL_PART(poffset, pcolor, 8.55, 167.5, 134, 67, 151.11, SHOP_PICTURE(poffset), SHOP_KIND(poffset) < 5) \
	SHOP_WHEEL_PART(poffset, pcolor, 52.55, 156.5, 46, 92, 151.11, SHOP_PICTURE(poffset), SHOP_KIND(poffset) >= 5)
#define SHOP_TILE_LENS(poffset, pcolor) \
	SHOP_WHEEL_PART(poffset, pcolor, 0, 140.55, 168.89, 128.9, 168.89, "inv_wheel" + SHOP_PLATE(poffset), 1) \
	SHOP_WHEEL_PART(poffset, pcolor, 8.95, 162.2, 151, 75.5, 168.89, SHOP_PICTURE(poffset), SHOP_KIND(poffset) < 5) \
	SHOP_WHEEL_PART(poffset, pcolor, 56.95, 147, 55, 110, 168.89, SHOP_PICTURE(poffset), SHOP_KIND(poffset) >= 5)

// The case comes closer for 1.5 seconds and lights up as it opens, then stays behind the wheel
#define SHOP_CASE_SIZE			(120 + 66 * sin(1.5708 * min(1, SHOP_TIME / 1500.0)))
#define SHOP_CASE(pcolor, pvisible) \
	itemDef \
	{ \
		rect			0 0 200 200 ITEMS_ALIGN \
		exp				rect X(320 - SHOP_CASE_SIZE / 2) \
		exp				rect Y(205 - SHOP_CASE_SIZE / 2) \
		exp				rect W(SHOP_CASE_SIZE) \
		exp				rect H(SHOP_CASE_SIZE) \
		style			WINDOW_STYLE_DVAR_SHADER \
		dvar			"sr_case_picture" \
		forecolor		pcolor \
		SHOP_VIEW("roll") \
		visible			when(pvisible) \
		decoration \
	}
#define SHOP_LAYER(px, py, pw, ph, pcolor, palpha, pvisible) \
	itemDef \
	{ \
		rect			px py pw ph ITEMS_ALIGN \
		style			WINDOW_STYLE_SHADER \
		background		"inv_rarity0" \
		forecolor		pcolor \
		palpha \
		SHOP_VIEW("roll") \
		visible			when(pvisible) \
		decoration \
	}
