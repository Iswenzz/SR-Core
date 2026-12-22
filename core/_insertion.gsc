#include sr\sys\_events;
#include sr\utils\_common;

main()
{
	event("spawn", ::onSpawn);
}

onSpawn()
{
	if (!level.dvar["insertion"])
		return;

	self endon("spawned");
	self endon("death");
	self endon("disconnect");

	insertionItem = "claymore_mp";
	self giveWeapon(insertionItem);
	self giveMaxAmmo(insertionItem);

	while (true)
	{
		self waittill("grenade_fire", entity, weapName);

		if (weapName != insertionItem)
			continue;

		self giveMaxAmmo(insertionItem);
		entity thread deleteOnDisconnect(self);
		self thread place(entity);
	}
}

// One lands at a time: a newer one takes the place of one still moving.
place(entity)
{
	self endon("disconnect");

	if (isDefined(self.insertionMoving))
		self.insertionMoving delete();
	self.insertionMoving = entity;

	entity waitTillNotMoving();
	if (!isDefined(entity))
		return;
	self.insertionMoving = undefined;

	spawn = spawnStruct();
	spawn.origin = entity.origin;
	spawn.angles = entity.angles;

	if (!self isPlaying() || !self isOnGround() || distance(self.origin, spawn.origin) > 48)
	{
		self iPrintln("^1You can't use insertion here");
		entity delete();
		return;
	}
	entity thread flareFx();

	if (isDefined(self.insertion))
		self.insertion delete();
	self.insertion = entity;

	self iPrintln("^2Insertion at " + spawn.origin);

	if (level.dvar["insertion_spawn"])
	{
		self.insertionSpawn = spawn;
		self cheat();
	}
}

flareFx()
{
	while (isDefined(self))
	{
		playFxOnTag(level.gfx["startnstop"], self, "tag_fx");
		wait 0.2;
	}
}
