#include sr\sys\_events;
#include sr\utils\_common;

main()
{
	event("connect", ::onConnect);
	event("spawn", ::onSpawn);
}

onConnect()
{
	self.antiLag = true;
	self.antiElevator = true;
}

init()
{
	self.run = fmt("%d%d", randomInt(99999), randomInt(99999));

	cheat = false;
	if (sr\core\_event::isEventStarted())
		cheat = true;
	if (self sr\core\_minigames::isInAnyQueue())
		cheat = true;
	if (self sr\core\_modes::isInAnyMode())
		cheat = true;
	if (isDefined(self.cheating) || isDefined(self.insertionSpawn))
		cheat = true;
	self.cheating = undefined;
	if (self isDemo())
		cheat = true;
	if (self isBot())
		cheat = true;
	self cheat(cheat);
}

onSpawn()
{
	self endon("spawned");
	self endon("death");
	self endon("disconnect");

	wait 1;

	if (self isCheat())
		return;

	self setRollback();

	while (true)
	{
		if (self setAntiLag() || self setAntiElevator())
			self rollback();
		else if (self isOnGround())
			self setRollback();
		wait 0.05;
	}
}

setAntiLag()
{
	if (self isAxis() || !self.antiLag)
		return false;

	return self getFPS() <= 10 || self getPing() >= 800;
}

setAntiElevator()
{
	if (self isAxis() || !self.antiElevator)
		return false;

	position = self.origin + (0, 0, 35);
    surface = self findClosestSurface(position);

    if (!isDefined(surface))
        return false;

	return distance(surface, position) == 14.875;
}

rollback()
{
	self setOrigin(self.previousOrigin);
	self setVelocity(self.previousVelocity);
	self setStance(self.previousStance);
}

setRollback()
{
	self.previousOrigin = self getOrigin();
	self.previousVelocity = self getVelocity();
	self.previousStance = self getStance();
}
