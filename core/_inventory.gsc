#include sr\sys\_events;
#include sr\utils\_common;

main()
{
	level.itemTypes = strTok("weapon character knife glove fx spray", " ");
	level.itemStats["spray"] = 979;
	level.itemStats["character"] = 980;
	level.itemStats["weapon"] = 981;
	level.itemStats["knife"] = 982;
	level.itemStats["glove"] = 985;
	level.itemStats["fx"] = 986;

	level.coinsPlayMinutes = 5;
	level.coinsPlay = 25;
	level.coinsXp = 50;
	level.freeKeys = 2;

	loadRarities();
	loadItems();
	loadCases();

	event("connect", ::onConnect);
	event("connect", ::playCoins);
}

loadRarities()
{
	level.rarities = [];
	table = "mp/rarityTable.csv";

	for (i = 0; !IsNullOrEmpty(tableLookup(table, 0, i, 0)); i++)
	{
		level.rarities[i]["name"] = tableLookup(table, 0, i, 1);
		level.rarities[i]["xp"] = int(tableLookup(table, 0, i, 2));
		level.rarities[i]["color"] = tableLookup(table, 0, i, 3);
	}
}

// The inventory shows the pv_ models: the view model of the item on one bone, centered so that it turns in place.
// The key is what the database stores and the number what the player's stats store: neither may change once
// an item is out. The id is only its row.
loadItems()
{
	level.items = [];
	level.itemNumbers = [];
	level.itemDefaults = [];
	level.itemGroups = [];
	level.itemKeys = [];
	table = "mp/inventoryTable.csv";

	for (i = 0; i < level.itemTypes.size; i++)
		level.itemNumbers[level.itemTypes[i]] = [];

	for (i = 0; !IsNullOrEmpty(tableLookup(table, 0, i, 0)); i++)
	{
		type = tableLookup(table, 0, i, 2);
		number = int(tableLookup(table, 0, i, 8));

		item = [];
		item["id"] = i;
		item["key"] = tableLookup(table, 0, i, 1);
		item["type"] = type;
		item["name"] = tableLookup(table, 0, i, 3);
		item["rarity"] = int(tableLookup(table, 0, i, 4));
		item["default"] = int(tableLookup(table, 0, i, 5));
		item["number"] = number;
		item["group"] = "";
		item["finish"] = 0;

		asset = tableLookup(table, 0, i, 6);
		extra = tableLookup(table, 0, i, 7);
		switch (type)
		{
			// The skins of one weapon file are its gunModel to gunModel16
			case "weapon":
			case "knife":
				item["item"] = asset + "_mp";
				precacheItem(item["item"]);
				item["preview"] = "pv_" + item["key"];
				item["group"] = asset;
				item["finish"] = int(extra);
				break;
			case "character":
				item["model"] = asset;
				item["preview"] = asset;
				break;
			case "glove":
				item["model"] = asset;
				if (item["key"] != "glove_invisible")
					item["preview"] = "pv_" + item["key"];
				break;
			case "fx":
				item["effect"] = asset;
				break;
			case "spray":
				item["effect"] = asset;
				break;
		}
		item["center"] = int(tableLookup(table, 0, i, 9));
		item["distance"] = int(tableLookup(table, 0, i, 10));
		if (isDefined(item["model"]))
			precacheModel(item["model"]);

		level.items[i] = item;
		level.itemNumbers[type][number] = i;
		level.itemKeys[item["key"]] = i;
		if (item["group"] != "")
			level.itemGroups[item["group"]][item["finish"]] = i;
		if (item["default"])
			level.itemDefaults[type] = i;
	}
}

loadCases()
{
	level.cases = [];
	table = "mp/caseTable.csv";

	for (i = 0; !IsNullOrEmpty(tableLookup(table, 0, i, 0)); i++)
	{
		crate = spawnStruct();
		crate.id = i;
		crate.key = tableLookup(table, 0, i, 1);
		crate.name = tableLookup(table, 0, i, 2);
		crate.price = int(tableLookup(table, 0, i, 3));
		crate.types = strTok(tableLookup(table, 0, i, 4), " ");
		crate.items = [];
		crate.pools = [];
		crate.weights = [];
		crate.weight = 0;

		// From the lowest quality to the highest, that is how the shop lists them
		for (rarity = 0; rarity < level.rarities.size; rarity++)
		{
			crate.pools[rarity] = [];
			// Percent with one decimal
			crate.weights[rarity] = int(float(tableLookup(table, 0, i, 6 + rarity)) * 10 + 0.5);
			for (j = 0; j < level.items.size; j++)
			{
				item = level.items[j];
				if (item["rarity"] != rarity || item["default"] || !Contains(crate.types, item["type"]))
					continue;

				crate.items[crate.items.size] = j;
				crate.pools[rarity][crate.pools[rarity].size] = j;
			}
			if (crate.pools[rarity].size)
				crate.weight += crate.weights[rarity];
		}
		level.cases[i] = crate;
	}
}

// A case without any item of a rarity shares that chance between the others.
rollItem(crate)
{
	roll = randomInt(crate.weight);
	for (rarity = 0; rarity < level.rarities.size; rarity++)
	{
		pool = crate.pools[rarity];
		if (!pool.size)
			continue;

		roll -= crate.weights[rarity];
		if (roll < 0)
			return pool[randomInt(pool.size)];
	}
	return crate.items[0];
}

onConnect()
{
	if (isDefined(self.pers["items"]))
		return;

	self.pers["items"] = [];
	self.pers["coins"] = 0;
	self.pers["unlock_key"] = 0;
	self.pers["coinXp"] = 0;
	self.pers["inventory"] = false;

	if (self isBot())
		return;
	if (self sr\sys\_admins::isAuth())
		self loadInventory();
	if (!isDefined(self))
		return;

	self sendCoins();
	self sr\menus\_inventory::sendLoadout();
	if (self.pers["unlock_key"])
		self thread remindKeys();
}

// Coins and unlock keys are rows of the inventory too. A row that is down to 0 stays, so the free keys are given only
// once.
loadInventory()
{
	id = self.id;

	critical_enter("mysql");

	request = SQL_Prepare("INSERT IGNORE INTO inventory (player, item, amount) VALUES (?, 'coins', 0), (?, 'unlock_key', ?)");
	SQL_BindParam(request, id, level.MYSQL_TYPE_STRING);
	SQL_BindParam(request, id, level.MYSQL_TYPE_STRING);
	SQL_BindParam(request, level.freeKeys, level.MYSQL_TYPE_LONG);
	SQL_Execute(request);
	AsyncWait(request);
	SQL_Free(request);

	request = SQL_Prepare("SELECT item, amount FROM inventory WHERE player = ?");
	SQL_BindParam(request, id, level.MYSQL_TYPE_STRING);
	SQL_Execute(request);
	AsyncWait(request);
	rows = SQL_FetchRowsDict(request);
	SQL_Free(request);

	critical_release("mysql");

	if (!isDefined(self) || !rows.size)
		return;

	for (i = 0; i < rows.size; i++)
	{
		switch (rows[i]["item"])
		{
			case "coins":
			case "unlock_key":
				self.pers[rows[i]["item"]] = rows[i]["amount"];
				break;
			// An item that is out of the game stays in the database
			default:
				if (isDefined(level.itemKeys[rows[i]["item"]]))
					self.pers["items"][rows[i]["item"]] = true;
				break;
		}
	}
	self.pers["inventory"] = true;
}

remindKeys()
{
	self endon("disconnect");
	self waittill("spawned_player");

	wait 4;
	if (self.pers["unlock_key"])
		self sr\huds\_notifications::show(fmt("^3Unlock keys: %d ^7in your Inventory", self.pers["unlock_key"]), 6);
}

// Nothing can be spent or won without the database behind it.
hasInventory()
{
	return isDefined(self.pers["inventory"]) && self.pers["inventory"];
}

isOwned(id)
{
	item = level.items[id];
	return item["default"] || (isDefined(self.pers["items"]) && isDefined(self.pers["items"][item["key"]]));
}

// Undefined for a knife, a spray or a trail when there is none: they have no default.
getEquipped(type)
{
	id = level.itemNumbers[type][self getStat(level.itemStats[type])];
	if (isDefined(id) && self isOwned(id))
		return level.items[id];
	if (isDefined(level.itemDefaults[type]))
		return level.items[level.itemDefaults[type]];
	return undefined;
}

isEquipped(id)
{
	item = self getEquipped(level.items[id]["type"]);
	return isDefined(item) && item["id"] == id;
}

equip(id)
{
	if (!self isOwned(id))
		return;

	item = level.items[id];
	self setStat(level.itemStats[item["type"]], item["number"]);
	self sr\menus\_inventory::sendLoadout();
	if (!self isPlaying())
		return;

	switch (item["type"])
	{
		case "character":
			self.pers["character"] = item["model"];
			self setModel(item["model"]);
			break;
		case "glove":
			self.pers["glove"] = item["model"];
			self setViewModel(item["model"]);
			break;
	}
}

unequip(type)
{
	self setStat(level.itemStats[type], 0);
	self sr\menus\_inventory::sendLoadout();
}

playCoins()
{
	self endon("connect");
	self endon("disconnect");

	for (minutes = 0; true; )
	{
		wait 60;
		if (!self isPlaying())
			continue;

		minutes++;
		if (minutes < level.coinsPlayMinutes)
			continue;

		minutes = 0;
		self thread giveCoins(level.coinsPlay);
	}
}

giveXpCoins(xp)
{
	if (!self hasInventory())
		return;

	self.pers["coinXp"] += xp;
	coins = int(self.pers["coinXp"] / level.coinsXp);
	self.pers["coinXp"] -= coins * level.coinsXp;
	self thread giveCoins(coins);
}

giveCoins(coins, reason)
{
	coins = int(coins);
	if (coins <= 0 || !self hasInventory())
		return;

	if (isDefined(reason))
		self sr\huds\_notifications::show(fmt("^3+%d coins ^7%s", coins, reason));
	self addAmount("coins", coins);
}

giveKeys(keys, reason)
{
	keys = int(keys);
	if (keys <= 0 || !self hasInventory())
		return;

	self sr\huds\_notifications::show(fmt("^3Unlock keys: +%d ^7%s", keys, reason));
	self addAmount("unlock_key", keys);
}

// No endon("disconnect") from here on: it would end the thread before it releases the database.
addAmount(item, amount)
{
	id = self.id;
	self.pers[item] += amount;
	self sendCoins();

	critical_enter("mysql");

	request = SQL_Prepare("UPDATE inventory SET amount = amount + ? WHERE player = ? AND item = ?");
	SQL_BindParam(request, amount, level.MYSQL_TYPE_LONG);
	SQL_BindParam(request, id, level.MYSQL_TYPE_STRING);
	SQL_BindParam(request, item, level.MYSQL_TYPE_STRING);
	SQL_Execute(request);
	AsyncWait(request);
	SQL_Free(request);

	critical_release("mysql");
}

sendCoins()
{
	self setClientDvars("sr_coins", self.pers["coins"], "sr_unlock_keys", self.pers["unlock_key"]);
	self sr\menus\_shop::sendOpen();
}

// Takes the price, then adds the item unless there is no key. The database checks the balance, so that neither
// two clicks nor two servers can spend it twice.
buy(player, currency, price, key)
{
	critical_enter("mysql");

	request = SQL_Prepare("UPDATE inventory SET amount = amount - ? WHERE player = ? AND item = ? AND amount >= ?");
	SQL_BindParam(request, price, level.MYSQL_TYPE_LONG);
	SQL_BindParam(request, player, level.MYSQL_TYPE_STRING);
	SQL_BindParam(request, currency, level.MYSQL_TYPE_STRING);
	SQL_BindParam(request, price, level.MYSQL_TYPE_LONG);
	SQL_Execute(request);
	paid = AsyncWait(request) == 2 && SQL_AffectedRows(request) == 1;
	SQL_Free(request);

	bought = paid;
	if (paid && isDefined(key))
	{
		request = SQL_Prepare("INSERT INTO inventory (player, item) VALUES (?, ?)");
		SQL_BindParam(request, player, level.MYSQL_TYPE_STRING);
		SQL_BindParam(request, key, level.MYSQL_TYPE_STRING);
		SQL_Execute(request);
		bought = AsyncWait(request) == 2 && SQL_AffectedRows(request) == 1;
		SQL_Free(request);
	}
	if (paid && !bought)
	{
		request = SQL_Prepare("UPDATE inventory SET amount = amount + ? WHERE player = ? AND item = ?");
		SQL_BindParam(request, price, level.MYSQL_TYPE_LONG);
		SQL_BindParam(request, player, level.MYSQL_TYPE_STRING);
		SQL_BindParam(request, currency, level.MYSQL_TYPE_STRING);
		SQL_Execute(request);
		AsyncWait(request);
		SQL_Free(request);
	}
	critical_release("mysql");

	return bought;
}

// An unlock key is spent on the item of the player's choice.
unlock(id)
{
	if (isDefined(self.buying) || !self hasInventory() || !self.pers["unlock_key"] || self isOwned(id))
		return false;

	self.buying = true;
	key = level.items[id]["key"];
	bought = buy(self.id, "unlock_key", 1, key);

	if (!isDefined(self))
		return false;

	self.buying = undefined;
	if (!bought)
		return false;

	self.pers["unlock_key"]--;
	self.pers["items"][key] = true;
	self sendCoins();
	comPrintLn("%s unlocked %s", self.id, key);
	return true;
}

// The item won, undefined when the case could not be bought.
openCase(crate)
{
	if (isDefined(self.buying) || !self hasInventory() || self.pers["coins"] < crate.price)
		return undefined;

	self.buying = true;
	won = spawnStruct();
	won.id = rollItem(crate);
	won.item = level.items[won.id];
	won.duplicate = self isOwned(won.id);
	won.xp = level.rarities[won.item["rarity"]]["xp"];

	key = undefined;
	if (!won.duplicate)
		key = won.item["key"];
	bought = buy(self.id, "coins", crate.price, key);

	if (!isDefined(self))
		return undefined;

	self.buying = undefined;
	if (!bought)
		return undefined;

	self.pers["coins"] -= crate.price;
	if (!won.duplicate)
		self.pers["items"][key] = true;
	comPrintLn("%s opened %s: %s%s", self.id, crate.name, won.item["key"], Ternary(won.duplicate, " (duplicate)", ""));
	return won;
}
