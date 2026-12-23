// Shared by the inventory, the shop and the main menu.
// Every item names the views it belongs to with pgate, a dvarTest and its showDvar: the engine checks those first, so
// an item of another view costs one dvar lookup and none of its expressions run. Those run on every frame, visible or
// not, and a table lookup compares every row: the server sends names and materials instead.
// A slot is six dvars: <slot> the name, _r the plate, _o 1 when it is owned, then _w for a wide picture or _t for a
// tall one, which is square when _s is 1.
// What the items are placed from: a menu can change it between two of them
#define ITEMS_ALIGN				HORIZONTAL_ALIGN_SUBLEFT VERTICAL_ALIGN_TOP
// The whole screen, for a menu with items out of the window: a click outside the rect of the menu never reaches them.
// An item placed by SR_ALIGN_TOP_SUBLEFT would take the alignment of this rect.
#define ITEMS_MENU_RECT			0 SR_WINDOW_Y 640 (480 - SR_WINDOW_Y) HORIZONTAL_ALIGN_FULLSCREEN VERTICAL_ALIGN_FULLSCREEN
#define ITEMS_PLATE				1 1 1 0.1
#define ITEMS_PURPLE			0.5 0.1 1 1
#define ITEMS_GOLD				1 0.8 0.3 1
#define ITEMS_MUTED				0.85 0.85 0.85 1

#define ITEMS_FILL(pgate, px, py, pw, ph, pcolor, pvisible) \
	itemDef \
	{ \
		rect			px py pw ph ITEMS_ALIGN \
		style			WINDOW_STYLE_FILLED \
		backcolor		pcolor \
		pgate \
		visible			pvisible \
		decoration \
	}

// The whole screen: the menu starts SR_WINDOW_Y lower
#define ITEMS_SCREEN(pgate, pstyle, pbackground) \
	itemDef \
	{ \
		rect			0 (0 - SR_WINDOW_Y) 640 480 HORIZONTAL_ALIGN_FULLSCREEN VERTICAL_ALIGN_FULLSCREEN \
		style			pstyle \
		pbackground \
		pgate \
		visible			1 \
		decoration \
	}

// ptext: exp text(...), or dvar "..." for one shown as it is
#define ITEMS_TEXT(pgate, px, py, pw, ph, ptext, pscale, palign, pcolor, pvisible) \
	itemDef \
	{ \
		type			ITEM_TYPE_TEXT \
		rect			px py pw ph ITEMS_ALIGN \
		ptext \
		textfont		UI_FONT_NORMAL \
		textscale		pscale \
		textstyle		ITEM_TEXTSTYLE_SHADOWED \
		textalign		palign \
		forecolor		pcolor \
		pgate \
		visible			pvisible \
		decoration \
	}

// The material named by a dvar, nothing while it is empty
#define ITEMS_PICTURE(pgate, pdvar, px, py, pw, ph) \
	itemDef \
	{ \
		rect			px py pw ph ITEMS_ALIGN \
		style			WINDOW_STYLE_DVAR_SHADER \
		dvar			pdvar \
		pgate \
		visible			when(dvarString(pdvar) != "") \
		decoration \
	}

#define ITEMS_HOVER(pid) \
	onFocus \
	{ \
		play "mouse_over"; \
		setLocalVarInt ui_rail_hover pid; \
	} \
	leaveFocus \
	{ \
		setLocalVarInt ui_rail_hover 0; \
	}

#define ITEMS_BUTTON(pgate, pid, px, py, pw, ph, ptext, pscale, pcolor, paction, pvisible) \
	ITEMS_FILL(pgate, px, py, pw, ph, pcolor, when(pvisible)) \
	ITEMS_FILL(pgate, px, py, pw, ph, 1 1 1 0.12, when(RAIL_HOVER(pid) && pvisible)) \
	itemDef \
	{ \
		type			ITEM_TYPE_BUTTON \
		rect			px py pw ph ITEMS_ALIGN \
		ptext \
		textfont		UI_FONT_NORMAL \
		textscale		pscale \
		textstyle		ITEM_TEXTSTYLE_SHADOWED \
		textalign		ITEM_ALIGN_MIDDLE_CENTER \
		forecolor		1 1 1 1 \
		pgate \
		visible			when(pvisible) \
		ITEMS_HOVER(pid) \
		action \
		{ \
			play "mouse_click"; \
			paction \
		} \
	}

// The purple of the open tab covers its whole height
#define ITEMS_TAB(pgate, pid, px, py, pw, ph, ptext, pactive, paction) \
	ITEMS_FILL(pgate, px, py, pw, ph, 0.5 0.1 1 0.4, when(pactive)) \
	ITEMS_BUTTON(pgate, pid, px, py, pw, ph, ptext, 0.27, 0 0 0 0, paction, 1)

#define ITEMS_TILE_FACE(pgate, pslot, px, py, pw, ph) \
		rect			px py pw ph ITEMS_ALIGN \
		style			WINDOW_STYLE_SHADER \
		background		"inv_rarity0" \
		exp				material(dvarString(pslot + "_r")) \
		dvar			pslot \
		textfont		UI_FONT_NORMAL \
		textscale		0.2 \
		textstyle		ITEM_TEXTSTYLE_SHADOWED \
		textalign		ITEM_ALIGN_BOTTOM_LEFT \
		textalignx		4 \
		textaligny		-6 \
		forecolor		1 1 1 1 \
		pgate \
		visible			when(dvarString(pslot) != "")

#define ITEMS_TILE_SHOWN(pgate, pslot, px, py, pw, ph) \
	itemDef \
	{ \
		type			ITEM_TYPE_TEXT \
		ITEMS_TILE_FACE(pgate, pslot, px, py, pw, ph) \
		decoration \
	}

// An item not owned has a plit of 0: its name is dimmed, its plate and its picture are darkened by sr_item
#define ITEMS_TILE(pgate, pslot, plit, paction, px, py, pw, ph) \
	itemDef \
	{ \
		type			ITEM_TYPE_BUTTON \
		ITEMS_TILE_FACE(pgate, pslot, px, py, pw, ph) \
		exp				forecolor A(min(1, max(0.6, plit))) \
		ITEMS_TILE_HOVER(px, py, pw, ph) \
		action \
		{ \
			play "mouse_click"; \
			setLocalVarInt ui_items_w 0; \
			paction \
		} \
	}

#define ITEMS_TILE_HOVER(px, py, pw, ph) \
	onFocus \
	{ \
		play "mouse_over"; \
		setLocalVarInt ui_items_x px; \
		setLocalVarInt ui_items_y py; \
		setLocalVarInt ui_items_w pw; \
		setLocalVarInt ui_items_h ph; \
	} \
	leaveFocus \
	{ \
		setLocalVarInt ui_items_w 0; \
	}

#define ITEMS_TILE_PICTURE(pgate, pdvar, plit, px, py, pw, ph) \
	itemDef \
	{ \
		rect			px py pw ph ITEMS_ALIGN \
		style			WINDOW_STYLE_DVAR_SHADER \
		dvar			pdvar \
		forecolor		1 1 1 1 \
		exp				forecolor A(min(1, max(0.6, plit))) \
		pgate \
		visible			when(dvarString(pdvar) != "") \
		decoration \
	}

// The rect is the one of a tall picture. A square one is pdx more to the left, pdy lower, pdw wider and pdh less high.
#define ITEMS_TILE_TALL(pgate, pdvar, psquare, plit, px, py, pw, ph, pdx, pdy, pdw, pdh) \
	itemDef \
	{ \
		rect			px py pw ph ITEMS_ALIGN \
		exp				rect X(px - pdx * dvarInt(psquare)) \
		exp				rect Y(py + pdy * dvarInt(psquare)) \
		exp				rect W(pw + pdw * dvarInt(psquare)) \
		exp				rect H(ph - pdh * dvarInt(psquare)) \
		style			WINDOW_STYLE_DVAR_SHADER \
		dvar			pdvar \
		forecolor		1 1 1 1 \
		exp				forecolor A(min(1, max(0.6, plit))) \
		pgate \
		visible			when(dvarString(pdvar) != "") \
		decoration \
	}

// Around the slot under the cursor
#define ITEMS_FRAME(pgate) \
	itemDef \
	{ \
		rect			0 0 1 1 ITEMS_ALIGN \
		exp				rect X(localVarInt(ui_items_x)) \
		exp				rect Y(localVarInt(ui_items_y)) \
		exp				rect W(localVarInt(ui_items_w)) \
		exp				rect H(localVarInt(ui_items_h)) \
		style			WINDOW_STYLE_EMPTY \
		border			1 \
		bordersize		1 \
		bordercolor		0 1 1 1 \
		pgate \
		visible			when(localVarInt(ui_items_w) > 0) \
		decoration \
	}
