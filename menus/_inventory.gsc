#include sr\sys\_events;
#include sr\utils\_common;

main()
{
	// The slots of the wall and of the list next to the preview, laid out in sr_inventory.menu
	level.inventorySlots = 21;
	level.inventoryRows = 12;

	level.inventoryTitles["weapon"] = "Weapons";
	level.inventoryTitles["character"] = "Characters";
	level.inventoryTitles["knife"] = "Knives";
	level.inventoryTitles["glove"] = "Gloves";
	level.inventoryTitles["fx"] = "Effects";
	level.inventoryTitles["spray"] = "Sprays";

	// The unlock keys among the ids of the items
	level.unlockTile = -1;

	menu("sr_inventory", "close", ::menu_Close);
	menu("sr_inventory", "back", ::menu_Back);
	menu("sr_inventory", "equip", ::menu_Equip);
	menu("sr_inventory", "unlock", ::menu_Unlock);
	menu("sr_inventory", "remove", ::menu_Remove);
	menu("-1", "inspect", ::menu_Inspect);
	menu_multiple("sr_inventory", "open", ::menu_Open);
	menu_multiple("sr_inventory", "filter", ::menu_Filter);
	menu_multiple("sr_inventory", "page", ::menu_Page);
	menu_multiple("sr_inventory", "item", ::menu_Item);
	menu_multiple("sr_inventory", "pick", ::menu_Pick);
	menu_multiple("sr_inventory", "list", ::menu_List);

	event("death", ::dropPreview);
	event("disconnect", ::deleteModel);
}

// The main menu gives the type to start on. The close of the shop is lost when both come in one frame.
menu_Open(args)
{
	if (isDefined(self.shopOpen))
		self sr\menus\_shop::menu_Close();

	self sr\core\_inventory::sendCoins();
	self setClientDvars(
		"sr_inv_count", fmt("%d of %d owned", self.pers["items"].size, countItems()),
		"sr_inv_linked", self sr\core\_inventory::hasInventory()
	);
	filter = IfUndef(args[1], "all");
	if (!Contains(level.itemTypes, filter))
		filter = "all";
	self showItems(filter);
}

menu_Close(arg)
{
	self endPreview();
}

menu_Back(arg)
{
	if (!isDefined(self.inventoryId) && !isDefined(self.inventoryKey))
		return;

	self endPreview();
	self.inventoryItems = self sortItems(self getItems(self.inventoryFilter));
	self sendWall();
}

menu_Filter(args)
{
	if (args[1] == "all" || Contains(level.itemTypes, args[1]))
		self showItems(args[1]);
}

menu_Page(args)
{
	if (!isDefined(self.inventoryItems))
		return;

	page = self.inventoryPage + Ternary(args[1] == "next", 1, -1);
	if (page < 0 || page >= self countPages())
		return;

	self.inventoryPage = page;
	self sendWall();
}

// Straight to the preview, with the skins of the item in the list, or every item of its type when it has none.
menu_Item(args)
{
	if (!isDefined(self.inventoryItems))
		return;

	id = self.inventoryItems[self.inventoryPage * level.inventorySlots + ToInt(args[1])];
	if (!isDefined(id))
		return;
	if (id == level.unlockTile)
	{
		self previewKey();
		return;
	}
	self.inventoryList = self sortItems(getSiblings(id));
	self showPage(id);
	self preview(id);
}

menu_Pick(args)
{
	if (!isDefined(self.inventoryId))
		return;

	id = self.inventoryList[self.inventoryListPage * level.inventoryRows + ToInt(args[1])];
	if (isDefined(id) && id != self.inventoryId)
		self preview(id);
}

menu_List(args)
{
	if (!isDefined(self.inventoryId))
		return;

	page = self.inventoryListPage + Ternary(args[1] == "next", 1, -1);
	if (page < 0 || page * level.inventoryRows >= self.inventoryList.size)
		return;

	self.inventoryListPage = page;
	self sendList();
}

menu_Equip(arg)
{
	if (!isDefined(self.inventoryId))
		return;

	self sr\core\_inventory::equip(self.inventoryId);
	self sendState();
	self sendList();
}

menu_Remove(arg)
{
	if (!isDefined(self.inventoryId) || !self sr\core\_inventory::isEquipped(self.inventoryId))
		return;

	self sr\core\_inventory::unequip(level.items[self.inventoryId]["type"]);
	self sendState();
	self sendList();
}

menu_Inspect(arg)
{
	if (self isPlaying())
		self inspectWeapon();
}

menu_Unlock(arg)
{
	id = self.inventoryId;
	if (!isDefined(id) || !self sr\core\_inventory::unlock(id))
		return;

	self sr\huds\_notifications::show(fmt("^5Unlocked ^7%s", level.items[id]["name"]));
	self setClientDvar("sr_inv_count", fmt("%d of %d owned", self.pers["items"].size, countItems()));
	if (!isDefined(self.inventoryId))
		return;

	self.inventoryList = self sortItems(self.inventoryList);
	self showPage(self.inventoryId);
	self sendState();
	self sendList();
}

showItems(filter)
{
	self.inventoryFilter = filter;
	self.inventoryPage = 0;
	self.inventoryItems = self sortItems(self getItems(filter));
	self sendWall();
}

// The unlock keys, the owned items from the best to the worst, then the others from the worst to the best.
sortItems(items)
{
	sorted = [];
	if (items.size && items[0] == level.unlockTile)
		sorted[0] = items[0];

	for (rarity = level.rarities.size - 1; rarity >= 0; rarity--)
		sorted = self addItems(sorted, items, rarity, true);
	for (rarity = 0; rarity < level.rarities.size; rarity++)
		sorted = self addItems(sorted, items, rarity, false);
	return sorted;
}

addItems(sorted, items, rarity, owned)
{
	for (i = 0; i < items.size; i++)
	{
		if (items[i] == level.unlockTile || level.items[items[i]]["rarity"] != rarity)
			continue;
		if (self sr\core\_inventory::isOwned(items[i]) == owned)
			sorted[sorted.size] = items[i];
	}
	return sorted;
}

// The skins of a weapon or a knife are one tile.
getItems(filter)
{
	items = [];
	if (filter == "all" && self.pers["unlock_key"])
		items[0] = level.unlockTile;

	for (i = 0; i < level.items.size; i++)
	{
		item = level.items[i];
		if (filter != "all" && item["type"] != filter)
			continue;
		if (item["group"] == "")
			items[items.size] = i;
		else if (!item["finish"])
			items[items.size] = self getSkin(item["group"]);
	}
	return items;
}

getSiblings(id)
{
	item = level.items[id];
	if (hasSkins(item))
		return level.itemGroups[item["group"]];
	return self getItems(item["type"]);
}

hasSkins(item)
{
	return item["group"] != "" && level.itemGroups[item["group"]].size > 1;
}

// The skin a weapon or a knife is shown with: the one equipped, else the first one owned.
getSkin(group)
{
	items = level.itemGroups[group];
	skin = undefined;
	for (i = 0; i < items.size; i++)
	{
		if (self sr\core\_inventory::isEquipped(items[i]))
			return items[i];
		if (!isDefined(skin) && self sr\core\_inventory::isOwned(items[i]))
			skin = items[i];
	}
	return IfUndef(skin, items[0]);
}

countItems()
{
	count = 0;
	for (i = 0; i < level.items.size; i++)
		count += !level.items[i]["default"];
	return count;
}

countPages()
{
	return int(ceil(self.inventoryItems.size / level.inventorySlots));
}

// The menu darkens the ones not owned and frames the equipped one, except among all the types.
sendWall()
{
	slots = level.inventorySlots;
	first = self.inventoryPage * slots;
	pages = self countPages();

	equipped = -1;
	if (self.inventoryFilter != "all")
		equipped = self findEquipped(self.inventoryItems, first, slots);

	self sr\menus\_shop::sendSlots(self.inventoryItems, first, slots);
	self setClientDvars(
		"sr_inv_filter", self.inventoryFilter,
		"sr_inv_equipped", equipped,
		"sr_inv_page", pageText(self.inventoryPage, pages),
		"sr_inv_button", "",
		"sr_inv_list", "",
		"sr_inv_view", "wall"
	);
}

pageText(page, pages)
{
	if (pages < 2)
		return "";
	return fmt("%d/%d", page + 1, pages);
}

findEquipped(items, first, count)
{
	for (i = 0; i < count && isDefined(items[first + i]); i++)
	{
		if (self sr\core\_inventory::isEquipped(items[first + i]))
			return i;
	}
	return -1;
}

// The page of the list an item is on.
showPage(id)
{
	for (i = 0; i < self.inventoryList.size; i++)
	{
		if (self.inventoryList[i] == id)
			self.inventoryListPage = int(i / level.inventoryRows);
	}
}

sendList()
{
	rows = level.inventoryRows;
	first = self.inventoryListPage * rows;
	item = level.items[self.inventoryId];

	title = level.inventoryTitles[item["type"]];
	if (hasSkins(item))
		title = level.items[level.itemGroups[item["group"]][0]]["name"];

	shown = -1;
	for (i = 0; i < rows; i++)
	{
		if (isDefined(self.inventoryList[first + i]) && self.inventoryList[first + i] == self.inventoryId)
			shown = i;
	}
	self sr\menus\_shop::sendSlots(self.inventoryList, first, rows);
	self setClientDvars(
		"sr_inv_title", title,
		"sr_inv_equipped", self findEquipped(self.inventoryList, first, rows),
		"sr_inv_shown", shown,
		"sr_inv_page", pageText(self.inventoryListPage, int(ceil(self.inventoryList.size / rows)))
	);
}

previewKey()
{
	self endPreview();
	self.inventoryKey = true;
	self hideWeapon();
	self sr\menus\_shop::sendSlots([], 0, level.inventoryRows);
	self setClientDvars(
		"sr_inv_title", "Unlock keys",
		"sr_inv_list", "",
		"sr_inv_equipped", -1,
		"sr_inv_shown", -1,
		"sr_inv_page", "",
		"sr_inv_name", fmt("Unlock key ^3x%d", self.pers["unlock_key"]),
		"sr_inv_info", "Pick any locked item and press Unlock",
		"sr_inv_picture", "inv_unlock_key",
		"sr_inv_view", "picture"
	);
}

preview(id)
{
	self.inventoryId = id;
	self hideWeapon();
	item = level.items[id];
	picture = "inv_" + item["picture"];

	mode = "model";
	if (item["type"] == "spray")
	{
		mode = "spray";
		picture = "inv_big_" + item["key"];
	}
	else if (item["type"] != "fx" && !isDefined(item["preview"]))
		mode = "picture";

	list = "wide";
	switch (item["type"])
	{
		case "character":	list = "tall";		break;
		case "spray":		list = "square";	break;
	}

	self sendList();
	self setClientDvars(
		"sr_inv_name", item["name"],
		"sr_inv_info", level.rarities[item["rarity"]]["name"],
		"sr_inv_picture", picture,
		"sr_inv_list", list,
		"sr_inv_view", mode
	);
	self sendState();

	if (item["type"] == "fx")
		self showTrail(item);
	else if (mode == "model")
		self showModel(item);
	else
		self clearModel();
}

sendState()
{
	button = "shop";
	if (self sr\core\_inventory::isEquipped(self.inventoryId))
		button = Ternary(level.items[self.inventoryId]["type"] == "fx", "remove", "equipped");
	else if (self sr\core\_inventory::isOwned(self.inventoryId))
		button = "equip";
	else if (self.pers["unlock_key"])
		button = "unlock";
	self setClientDvar("sr_inv_button", button);
}

// Drawn for the player alone, right of the list. The model stays the same one from item to item, so that it never
// stops turning.
showModel(item)
{
	placed = isDefined(self.inventoryModel);
	if (!placed)
		self placeModel(item);

	origin = self.inventoryEye + getPreviewOffset(self.inventoryYaw, self getPreviewDistance(item)) - (0, 0, item["center"]);
	if (!placed || item["type"] == "character")
		self.inventoryModel.origin = origin;
	else if (origin != self.inventoryOrigin)
		self.inventoryModel moveTo(origin, 0.3, 0, 0.2);
	self.inventoryOrigin = origin;

	// Only a player has animations: the model is left empty and the server draws one instead
	model = item["preview"];
	if (item["type"] == "character" && self showCharacter(item, origin))
		model = "tag_origin";
	else
		self hidePreviewPlayer();
	if (registerModel(model))
		self.inventoryModel setModel(model);
}

// Standing with the equipped weapon in hand. False when the server has no free slot for it.
showCharacter(item, origin)
{
	weapon = self sr\core\_inventory::getEquipped("weapon")["item"];
	animation = Ternary(weaponClass(weapon) == "pistol", "pb_stand_alert_pistol", "pb_stand_alert");
	return self showPreviewPlayer(item["preview"], origin, self.inventoryYaw + 180, weapon, animation);
}

showTrail(item)
{
	self clearModel();
	self placeModel(item);
	self.inventoryModel.origin = self.inventoryEye + getPreviewOffset(self.inventoryYaw, self getPreviewDistance(item));
	self.inventoryModel thread moveTrail(item, anglesToRight((0, self.inventoryYaw, 0)) * 25);
}

// The player is turned to the side with the most room, the one they face when there is enough.
placeModel(item)
{
	if (!isDefined(self.inventoryCamera) && self getStat(988))
	{
		self.inventoryCamera = true;
		self setClientDvar("cg_thirdperson", 0);
	}

	eye = self sr\utils\_math::eyePos();
	facing = self getPlayerAngles()[1];
	yaw = facing;
	distance = self getPreviewDistance(item) * 1.25;
	room = 0;
	for (i = 0; i < 8 && room < 1; i++)
	{
		free = bulletTrace(eye, eye + getPreviewOffset(facing + i * 45, distance), false, self)["fraction"];
		if (free > room)
		{
			room = free;
			yaw = facing + i * 45;
		}
	}
	self setPlayerAngles((0, yaw, 0));
	self.inventoryEye = eye;
	self.inventoryYaw = yaw;

	self.inventoryModel = spawn("script_model", eye);
	self.inventoryModel setModel("tag_origin");
	self.inventoryModel hide();
	self.inventoryModel showToPlayer(self);
	if (item["type"] == "fx")
		return;

	self.inventoryModel.angles = (0, yaw + Ternary(item["type"] == "character", 180, 90), 0);
	self.inventoryModel thread turnModel();
}

// A character fills four fifths of the height of the screen, whatever the field of view.
getPreviewDistance(item)
{
	if (item["type"] != "character")
		return item["distance"];
	return item["center"] * 1.25 / self sr\utils\_math::calculateFov()[1];
}

// The middle of the free part of the menu.
getPreviewOffset(yaw, distance)
{
	angles = (0, yaw, 0);
	return anglesToForward(angles) * distance + anglesToRight(angles) * distance * 0.33;
}

turnModel()
{
	self endon("death");

	while (true)
	{
		self rotateYaw(3600, 60);
		wait 60;
	}
}

moveTrail(item, side)
{
	self endon("death");

	origin = self.origin;
	wait 0.05;
	self sr\fx\_trail::play(item);

	while (true)
	{
		self moveTo(origin + side, 1, 0.15, 0.15);
		wait 1;
		self moveTo(origin - side, 1, 0.15, 0.15);
		wait 1;
	}
}

hideWeapon()
{
	if (isDefined(self.inventoryWeapon) || !self isPlaying())
		return;

	self.inventoryWeapon = true;
	self disableWeapons();
}

endPreview()
{
	if (isDefined(self.inventoryCamera))
		self setClientDvar("cg_thirdperson", 1);
	// They stay off until the match starts
	if (isDefined(self.inventoryWeapon) && game["state"] != "readyup")
		self enableWeapons();
	self dropPreview();
}

dropPreview()
{
	self.inventoryCamera = undefined;
	self.inventoryWeapon = undefined;
	self.inventoryKey = undefined;
	self.inventoryId = undefined;
	self clearModel();
}

clearModel()
{
	self hidePreviewPlayer();
	self deleteModel();
}

// All that is left to do on a disconnect: the server has removed the player and the preview by then.
deleteModel()
{
	if (isDefined(self.inventoryModel))
		self.inventoryModel delete();
}

// What the main menu shows of the inventory.
sendLoadout()
{
	none["fx"] = "No effect";
	none["knife"] = "Default knife";
	none["spray"] = "No spray";
	types = strTok("weapon character knife glove fx spray", " ");
	for (i = 0; i < types.size; i++)
	{
		slot = "sr_main_" + types[i];
		item = self sr\core\_inventory::getEquipped(types[i]);
		if (isDefined(item))
		{
			self sr\menus\_shop::queueSlot(slot, item["id"]);
			continue;
		}
		self sr\menus\_shop::queueSlot(slot);
		self sr\menus\_shop::queueDvar(slot, none[types[i]]);
		self sr\menus\_shop::queueDvar(slot + "_r", "inv_plate");
	}
	self sr\menus\_shop::sendQueue();
}
