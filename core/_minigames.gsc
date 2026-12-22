#include sr\sys\_events;
#include sr\utils\_common;

main()
{
	level.minigames = [];

	event("disconnect", ::removeFromAllQueue);
}

createMinigame(minigame)
{
	level.minigames[minigame] = spawnStruct();
	level.minigames[minigame].name = minigame;
	level.minigames[minigame].queue = [];
}

isInQueue(minigame)
{
	if (!isDefined(level.minigames[minigame]))
		return false;
	return Contains(level.minigames[minigame].queue, self);
}

isInOtherQueue(minigame)
{
	if (self sr\core\_modes::isInAnyMode())
	{
		self pm("^1Already in a different mode.");
		return true;
	}

	keys = getArrayKeys(level.minigames);
	for (i = 0; i < keys.size; i++)
	{
		if (keys[i] == minigame)
			continue;

		if (self isInQueue(keys[i]))
		{
			self pm("^1Already in a different mode.");
			return true;
		}
	}
	return false;
}

isInAnyQueue()
{
	keys = getArrayKeys(level.minigames);
	for (i = 0; i < keys.size; i++)
	{
		if (self isInQueue(keys[i]))
			return true;
	}
	return false;
}

addToQueue(minigame)
{
	if (self isInQueue(minigame))
		return;

	self cheat();
	index = level.minigames[minigame].queue.size;
	level.minigames[minigame].queue[index] = self;
}

removeFromQueue(minigame)
{
	queue = Remove(level.minigames[minigame].queue, self);
	level.minigames[minigame].queue = queue;
	self minigameSpawn(undefined);
}

// Puts back in the game a player who was not in it, unless an event or the end of the map forbids it.
spawnAfterLeave(playing)
{
	if (playing || !level.allowSpawn || game["state"] == "end" || game["state"] == "round ended")
		return;
	self eventSpawn(true);
}

removeFromAllQueue()
{
	minigames = getArrayKeys(level.minigames);
	for (i = 0; i < minigames.size; i++)
		self removeFromQueue(minigames[i]);
}

pickRandomPlayers(minigame, amount)
{
	return pickRandom(level.minigames[minigame].queue, amount);
}

minigameSpawn(spawn)
{
	self.minigameSpawn = spawn;
}
