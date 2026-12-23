// The pages beside the rail of the settings and controls windows.
#include "ui/shared/frame_layout.inc"

// A page is as high as its window, so its rows start at the top of it.
#undef SR_WINDOW_HEADER_H
#define SR_WINDOW_HEADER_H		0

#undef LAYOUT_TEXTALIGN
#define	LAYOUT_TEXTALIGN		ITEM_ALIGN_MIDDLE_LEFT

#undef LAYOUT_TEXTSIZE
#define LAYOUT_TEXTSIZE			0.28

#undef LAYOUT_SIZE_X
#define LAYOUT_SIZE_X 			109

#undef LAYOUT_SIZE_Y
#define LAYOUT_SIZE_Y 			24

// Two columns of 15 rows between the window's rail and its right edge, 14 from both, 11 from the top and the bottom.
// An item adds its page's x, which already starts at the rail, on top of this offset from the screen centre.
#undef LAYOUT_X_START
#define LAYOUT_X_START			-306

#undef LAYOUT_Y_START
#define LAYOUT_Y_START			11

#undef	LAYOUT_X_SPACING
#define LAYOUT_X_SPACING 		237

#undef	LAYOUT_Y_COUNT
#define LAYOUT_Y_COUNT 			15

#undef BUTTON_SIZE_X
#define BUTTON_SIZE_X 			225

// A row: the caption 10 from its left edge, then the value on a darker plate, 10 from the left of that.
#undef LAYOUT_TEXT_OFFSET_X
#define LAYOUT_TEXT_OFFSET_X 	10

#undef LAYOUT_VALUE_X
#define LAYOUT_VALUE_X			119

#undef LAYOUT_ROW_COLOR
#define LAYOUT_ROW_COLOR		0 0 0 0.32

#undef LAYOUT_EDIT_X
#define LAYOUT_EDIT_X			(LAYOUT_VALUE_X + 10)

#undef BUTTON_DVAR_WIDTH_OFFSET
#define BUTTON_DVAR_WIDTH_OFFSET	(BUTTON_SIZE_X - LAYOUT_SIZE_X)

// The bar of a slider is 96 wide
#undef LAYOUT_SLIDER_X
#define LAYOUT_SLIDER_X			(LAYOUT_VALUE_X + 5)

// The same row for a page with keys and values of its own
#undef SR_KEY_SIZE_X
#define SR_KEY_SIZE_X			LAYOUT_VALUE_X

#undef SR_KEY_OFFSET_X
#define SR_KEY_OFFSET_X			LAYOUT_TEXT_OFFSET_X

#undef SR_VALUE_OFFSET_X
#define SR_VALUE_OFFSET_X		LAYOUT_TEXT_OFFSET_X

#undef SR_TEXTALIGN_VALUE
#define SR_TEXTALIGN_VALUE		ITEM_ALIGN_MIDDLE_LEFT

#undef SR_VALUE_SIZE_X
#define SR_VALUE_SIZE_X			(BUTTON_SIZE_X - LAYOUT_VALUE_X)

#undef SR_KV_GAP
#define SR_KV_GAP				0

#undef SR_KV_BACKCOLOR
#define SR_KV_BACKCOLOR			LAYOUT_ROW_COLOR

#undef SR_VALUE_BACKCOLOR
#define SR_VALUE_BACKCOLOR		0 0 0 0.54

// The last line of the right column, for the Apply button and the help of the key bindings. Both add the page's y to
// the bottom of the screen.
#undef PAGE_APPLY_LOOK
#define PAGE_APPLY_LOOK \
	rect			51 -105 105 24 HORIZONTAL_ALIGN_CENTER VERTICAL_ALIGN_BOTTOM \
	style			WINDOW_STYLE_FILLED \
	backcolor		0.5 0.1 1 1 \
	textfont		UI_FONT_NORMAL \
	textscale		0.3 \
	textstyle		ITEM_TEXTSTYLE_SHADOWED \
	textalign		ITEM_ALIGN_MIDDLE_CENTER

#undef KEYBINDHELP_RECT
#define KEYBINDHELP_RECT		LAYOUT_X_START -105 462 24 HORIZONTAL_ALIGN_CENTER VERTICAL_ALIGN_BOTTOM
