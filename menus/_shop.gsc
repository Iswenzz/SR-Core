#include sr\sys\_events;
#include sr\utils\_common;

main()
{
	// The wheel, laid out in sr_shop.menu: it stops on the tile of the item won, rollTime after the click.
	level.shopSlots = 14;
	level.rollSlots = 48;
	level.rollWinner = 44;
	level.rollTime = 8.1;
	level.rollSounds = strTok("case_reveal_rare case_reveal_rare case_reveal_epic case_reveal_legendary case_reveal_mythic", " ");

	menu("sr_shop", "open", ::menu_Open);
	menu("sr_shop", "close", ::menu_Close);
	menu("sr_shop", "back", ::menu_Back);
	menu("sr_shop", "roll", ::menu_Roll);
	menu("sr_shop", "still", ::menu_Roll);
	menu("sr_shop", "equip", ::menu_Equip);
	menu_multiple("sr_shop", "case", ::menu_Case);
	menu_multiple("sr_shop", "page", ::menu_Page);

	event("connect", ::hideWheel);
}

// The close of the inventory is lost when both come in one frame.
menu_Open(arg)
{
	self sr\menus\_inventory::endPreview();
	self.shopOpen = true;
	self.shopCase = undefined;
	self.shopWon = undefined;
	self sr\core\_inventory::sendCoins();
	self setClientDvars("sr_shop_view", "list", "sr_shop_open", "", "sr_shop_linked", self sr\core\_inventory::hasInventory());
}

menu_Close(arg)
{
	self.shopCase = undefined;
	self.shopOpen = undefined;
	self stopLocalSound("case_roll");
	self showPrizes();
}

menu_Back(arg)
{
	self.shopCase = undefined;
	self setClientDvars("sr_shop_view", "list", "sr_shop_open", "");
}

menu_Case(args)
{
	crate = level.cases[ToInt(args[1])];
	if (!isDefined(crate) || isDefined(self.rolling))
		return;

	self.shopCase = crate;
	self.shopPage = 0;
	self.shopWon = undefined;
	self sendItems();
	self sendWheel();
	self setClientDvars(
		"sr_case_name", crate.name,
		"sr_case_picture", "inv_case_" + crate.key,
		"sr_case_price", fmt("%d coins to open", crate.price),
		"sr_shop_view", "case"
	);
	self sendOpen();
}

// Whether the case on screen can be opened. The coins can change at any time.
sendOpen()
{
	if (!isDefined(self.shopCase) || isDefined(self.rolling))
		return;

	open = "no";
	if (self sr\core\_inventory::hasInventory() && self.pers["coins"] >= self.shopCase.price)
		open = "yes";
	self setClientDvar("sr_shop_open", open);
}

menu_Page(args)
{
	if (!isDefined(self.shopCase))
		return;

	page = self.shopPage + Ternary(args[1] == "next", 1, -1);
	if (page < 0 || page >= ceil(self.shopCase.items.size / level.shopSlots))
		return;

	self.shopPage = page;
	self sendItems();
}

menu_Equip(arg)
{
	if (!isDefined(self.shopWon))
		return;

	self sr\core\_inventory::equip(self.shopWon);
	self setClientDvar("sr_roll_equip", 2);
}

menu_Roll(arg)
{
	crate = self.shopCase;
	if (isDefined(self.rolling))
		return;
	if (!isDefined(crate))
	{
		self menu_Back();
		return;
	}

	self.rolling = true;
	self.shopWon = undefined;
	self.rollPrize = undefined;
	start = getTime();
	self.rollStart = start;
	self.rollCase = crate;
	self thread showWheel(start);
	won = self sr\core\_inventory::openCase(crate);

	if (!isDefined(self))
		return;

	if (!isDefined(won))
	{
		self.rolling = undefined;
		self.rollStart = undefined;
		self stopLocalSound("case_roll");
		self setClientDvars("sr_roll_text", "^1The case could not be opened", "sr_shop_view", "error");
		self sendOpen();
		return;
	}
	self.rollPrize = won;
	self sendPrize(won);
	self sr\core\_inventory::sendCoins();

	left = level.rollTime - (getTime() - start) / 1000;
	if (arg == "still")
	{
		comPrintLn("%s has no wheel: the menu could not read its clock", self.id);
		self stopLocalSound("case_roll");
		left = 0;
	}
	if (left > 0)
		wait left;
	if (!isDefined(self))
		return;

	self.rolling = undefined;
	self.shopWon = won.id;

	// No coins for it: a case would pay back part of its price
	if (won.duplicate)
		self thread sr\core\_rank::giveRankXP("", won.xp, true);

	// Closed meanwhile: the shop may be open again, on its list
	if (isDefined(self.shopCase))
	{
		self setClientDvars("sr_roll_text", prizeText(won), "sr_roll_equip", 1, "sr_shop_view", "won");
		// The next wheel, for Open again: before the button is back
		self playLocalSound(level.rollSounds[won.item["rarity"]]);
		self sendWheel();
		self sendOpen();
	}
	self announcePrize(won, crate);
}

// The last tile of the wheel, and the picture shown once it stops.
sendPrize(won)
{
	self queueTile(level.rollWinner, won.id);
	self sendQueue();
	self setClientDvars(
		"sr_won_name", won.item["name"],
		"sr_won_info", level.rarities[won.item["rarity"]]["name"],
		"sr_won_plate", "inv_rarity" + won.item["rarity"],
		"sr_won_wide", getPicture(won.item, false),
		"sr_won_tall", getPicture(won.item, true)
	);
}

prizeText(won)
{
	if (won.duplicate)
		return fmt("Duplicate: ^3+%d XP", won.xp);
	return "^2New item";
}

// Everyone who follows the player sees the wheel on their HUD: sr_hud.menu. A HUD has no clock to read, so the server
// sends the time.
showWheel(start)
{
	number = self getEntityNumber();
	end = start + level.rollTime * 1000 + 4000;

	while (isDefined(self) && isDefined(self.rollStart) && self.rollStart == start && getTime() < end)
	{
		players = getAllPlayers();
		for (i = 0; i < players.size; i++)
			players[i] watchWheel(self, number, getTime() - start);
		wait 0.05;
	}
	// Another case already: its own loop goes on
	if (isDefined(self) && isDefined(self.rollStart) && self.rollStart != start)
		return;

	players = getAllPlayers();
	for (i = 0; i < players.size; i++)
	{
		if (isDefined(players[i].wheelOf) && players[i].wheelOf == number)
			players[i] hideWheel();
	}
}

// The shop uses the same dvars: whoever has it open does not watch.
watchWheel(player, number, time)
{
	followed = self getSpectatorClient();
	if (self == player || !isDefined(followed) || followed != player || isDefined(self.shopOpen))
	{
		if (isDefined(self.wheelOf) && self.wheelOf == number)
			self hideWheel();
		return;
	}

	if (!isDefined(self.wheelOf) || self.wheelOf != number || self.wheelStart != player.rollStart)
	{
		self.wheelOf = number;
		self.wheelStart = player.rollStart;
		self.wheelPrize = undefined;
		self.wheelEnded = undefined;

		for (i = 0; i < level.rollSlots; i++)
		{
			self queueDvar("sr_roll_" + i, player.dvarsSent["sr_roll_" + i]);
			self queueDvar("sr_roll_" + i + "_r", player.dvarsSent["sr_roll_" + i + "_r"]);
		}
		self sendQueue();
		self setClientDvars(
			"sr_watch_title", fmt("%s ^7opens a %s", player.shortName, player.rollCase.name),
			"sr_case_picture", "inv_case_" + player.rollCase.key,
			"sr_roll_stop", player.rollStop,
			"sr_watch_time", time,
			"sr_watch_view", "roll"
		);
		// Its clicks would not match a wheel that already turns
		if (time < 500)
			self playLocalSound("case_roll");
	}

	if (!isDefined(self.wheelPrize) && isDefined(player.rollPrize))
	{
		self.wheelPrize = true;
		self sendPrize(player.rollPrize);
	}

	if (time < level.rollTime * 1000 || !isDefined(self.wheelPrize))
		self setClientDvar("sr_watch_time", time);
	else if (!isDefined(self.wheelEnded))
	{
		self.wheelEnded = true;
		self setClientDvars("sr_roll_text", prizeText(player.rollPrize), "sr_watch_view", "won");
		self playLocalSound(level.rollSounds[player.rollPrize.item["rarity"]]);
	}
}

hideWheel()
{
	if (isDefined(self.wheelOf))
		self stopLocalSound("case_roll");
	self.wheelOf = undefined;
	self setClientDvar("sr_watch_view", "");
}

// The winner always gets a notification, the chat only hears of new items above Common.
announcePrize(won, crate)
{
	prize = level.rarities[won.item["rarity"]]["color"] + won.item["name"];
	if (won.duplicate)
		text = fmt("^7Duplicate: %s ^3+%d XP", prize, won.xp);
	else
		text = fmt("^7New item: %s", prize);

	if (!isDefined(self.shopPrizes))
		self.shopPrizes = [];
	self.shopPrizes[self.shopPrizes.size] = text;
	if (!isDefined(self.shopOpen))
		self showPrizes();

	if (!won.duplicate && won.item["rarity"])
		self message(fmt("^5%s ^7opened a %s: %s", self.shortName, crate.name, prize));
}

// The window of the shop would hide them: they wait for it to close, and only the last ones are left.
showPrizes()
{
	if (!isDefined(self.shopPrizes))
		return;

	for (i = int(max(0, self.shopPrizes.size - 3)); i < self.shopPrizes.size; i++)
		self sr\huds\_notifications::show(self.shopPrizes[i], 5);
	self.shopPrizes = undefined;
}

sendItems()
{
	crate = self.shopCase;
	pages = int(ceil(crate.items.size / level.shopSlots));
	page = "";
	if (pages > 1)
		page = fmt("%d/%d", self.shopPage + 1, pages);

	self setClientDvar("sr_case_page", page);
	self sendSlots(crate.items, self.shopPage * level.shopSlots, level.shopSlots);
}

// The tiles are only there to be seen, all but the one the server overwrites with the item won.
sendWheel()
{
	for (i = 0; i < level.rollSlots; i++)
		self queueTile(i, sr\core\_inventory::rollItem(self.shopCase));
	self sendQueue();

	self.rollStop = randomFloatRange(0.1, 0.9);
	self setClientDvar("sr_roll_stop", self.rollStop);
}

queueTile(index, id)
{
	item = level.items[id];
	plate = item["rarity"];
	if (item["type"] == "character")
		plate += level.rarities.size;

	self queueDvar("sr_roll_" + index, item["key"]);
	self queueDvar("sr_roll_" + index + "_r", plate);
}

// The slots of a wall, ready to draw.
sendSlots(ids, first, count)
{
	for (i = 0; i < count; i++)
		self queueSlot("sr_slot_" + i, ids[first + i]);
	self sendQueue();
}

// Six dvars for each slot, see sr_items.inc. An undefined id leaves it empty.
queueSlot(slot, id)
{
	name = "";
	plate = "";
	wide = "";
	tall = "";
	square = 0;
	owned = 0;

	if (isDefined(id) && id == level.unlockTile)
	{
		name = fmt("Unlock key ^3x%d", self.pers["unlock_key"]);
		plate = "inv_plate";
		wide = "inv_unlock_key";
		owned = 1;
	}
	else if (isDefined(id))
	{
		item = level.items[id];
		name = item["name"];
		plate = "inv_rarity" + item["rarity"];
		wide = getPicture(item, false);
		tall = getPicture(item, true);
		owned = self sr\core\_inventory::isOwned(id);
		if (item["type"] == "spray")
		{
			wide = "";
			tall = "inv_big_" + item["key"];
			square = 1;
		}
	}
	self queueDvar(slot, name);
	self queueDvar(slot + "_r", plate);
	self queueDvar(slot + "_w", wide);
	self queueDvar(slot + "_t", tall);
	self queueDvar(slot + "_s", square);
	self queueDvar(slot + "_o", owned);
}

// Characters are the only tall pictures.
getPicture(item, tall)
{
	if ((item["type"] == "character") != tall)
		return "";
	return "inv_" + item["picture"];
}

// Only for dvars the menus never set themselves: those the player already has are not sent again.
queueDvar(name, value)
{
	if (!isDefined(self.dvarsSent))
		self.dvarsSent = [];
	if (isDefined(self.dvarsSent[name]) && self.dvarsSent[name] == value)
		return;

	index = 0;
	if (isDefined(self.dvarsQueue))
		index = self.dvarsQueue.size;
	self.dvarsSent[name] = value;
	self.dvarsQueue[index] = name;
}

// Eight dvars for each command.
sendQueue()
{
	names = self.dvarsQueue;
	self.dvarsQueue = undefined;
	if (!isDefined(names))
		return;

	sent = self.dvarsSent;
	for (i = 0; i + 8 <= names.size; i += 8)
	{
		self setClientDvars(
			names[i], sent[names[i]],
			names[i + 1], sent[names[i + 1]],
			names[i + 2], sent[names[i + 2]],
			names[i + 3], sent[names[i + 3]],
			names[i + 4], sent[names[i + 4]],
			names[i + 5], sent[names[i + 5]],
			names[i + 6], sent[names[i + 6]],
			names[i + 7], sent[names[i + 7]]
		);
	}
	for (; i < names.size; i++)
		self setClientDvar(names[i], sent[names[i]]);
}
