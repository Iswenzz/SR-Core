#include sr\sys\_events;
#include sr\utils\_common;

main()
{
	sr\core\_minigames::createMinigame("bomberman");

	level.bombermanGrid = [];
	level.bombermanOrigin = (6647, -9666, 65);
	level.bombermanSpawns = [];
	level.bombermanPlayersInRoom = [];
	level.bombermanStarted = false;
	level.bombermanMaxX = 12;
	level.bombermanMaxY = 12;
	level.bombermanAllowed = false;

	event("spawn", ::onSpawn);

	thread bomberman();
}

bomberman()
{
	level endon("end map");
	level endon("game over");
	level endon("intermission");

	while (true)
	{
		level.bombermanStarted = false;

		wait 1;
		if (!canStart())
			continue;

		level.bombermanPlayersInRoom = [];

		createGrid(12, 12);
		sendPlayers();
		watchGame();

		wait 6;
	}
}

onSpawn()
{
	self endon("spawned");
	self endon("death");
	self endon("disconnect");

	if (!sr\core\_minigames::isInQueue("bomberman"))
		return;

	self waittill("speedrun");
	self.huds["speedrun"]["name"] setText("^3Bomberman");
	self.huds["speedrun"]["row2"] setText(fmt("Bombs            ^2%d", self.bombs));
	self.huds["speedrun"]["row2"].label = level.texts["empty"];
	self.huds["speedrun"]["row3"] setText(fmt("Bonus             ^3%d", 0));
	self.huds["speedrun"]["row3"].label = level.texts["empty"];
}

join()
{
	self sr\core\_minigames::addToQueue("bomberman");

	self message(fmt("%s ^7joined bomberman! [^3!bomberman^7] [^1%d^7]",
		self.name, level.minigames["bomberman"].queue.size));
}

leave()
{
	playing = self isPlaying();
	level.bombermanPlayersInRoom = Remove(level.bombermanPlayersInRoom, self);
	self sr\core\_minigames::removeFromQueue("bomberman");

	self setClientDvars(
		"cg_drawFriendlyNames", 1,
		"cg_thirdPerson", 0,
		"cg_thirdPersonRange", 120
	);

	self unlink();
	self sr\core\_teams::setTeam("allies");
	self.bombermanWon = false;
	self.teamKill = false;

	self pm("You left bomberman!");
	self suicide();
	self sr\core\_minigames::spawnAfterLeave(playing);
}

sendPlayers()
{
	spawns = getSpawns();
	count = level.minigames["bomberman"].queue.size;
	if (count > 4)
		count = 4;
	if (count > spawns.size)
		count = spawns.size;

	level.bombermanSpawns = pickRandom(spawns, count);
	level.bombermanPlayersInRoom = sr\core\_minigames::pickRandomPlayers("bomberman", count);

	foreachCall(level.minigames["bomberman"].queue, ::spawnPlayerInSpec);
	for (i = 0; i < level.bombermanPlayersInRoom.size; i++)
		level.bombermanPlayersInRoom[i] spawnPlayerInRoom(i);
}

spawnPlayerInRoom(spawnIndex)
{
	self endon("disconnect");

	self.bombs = 1;
	self.bombRadius = 64;

	self.teamKill = true;
	self.bombermanWon = false;
	self sr\core\_teams::setTeam("axis");
	self setClientDvar("cg_thirdPerson", 1);
	self setClientDvar("cg_thirdPersonRange", 500);

	self sr\core\_minigames::minigameSpawn(level.bombermanSpawns[spawnIndex]);
	self eventSpawn(true);
	self takeAllWeapons();
	self thread watchPlayer();

	self allowJump(false);
	self allowSprint(false);
}

spawnPlayerInSpec()
{
	self endon("disconnect");
	self.teamKill = false;
	self sr\core\_teams::setSpectator();
}

watchGameTimer()
{
	level endon("bomberman ended");
	wait 60 * 4;
	level notify("bomberman ended");
}

watchGame()
{
	level endon("end map");
	level endon("game over");
	level endon("intermission");
	level endon("bomberman ended");

	level.bombermanStarted = true;
	thread watchGameTimer();

	while (true)
	{
		wait 0.5;

		if (playersAlive() >= 2)
			continue;

		level.bombermanStarted = false;
		level notify("bomberman ended");
	}
}

watchPlayer()
{
	level endon("bomberman ended");
	self endon("death");
	self endon("disconnect");

	while (true)
	{
		while (!self.bombs || !self useButtonPressed())
			wait 0.05;

		self thread spawnBomb();

		while (self useButtonPressed())
			wait 0.05;
		wait 0.1;
	}
}

spawnBomb()
{
	self.bombs--;

	bomb = spawnStruct();
	bomb.owner = self;
	bomb.origin = self.origin;
	bomb.radius = self.bombRadius;

	bomb.model = spawn("script_model", bomb.origin);
	bomb.model setModel("chicken");

	wait 3;

	bomb bombRadius();
	playFX(level.gfx["explosion"], bomb.origin);
	bomb.model delete();

	self.bombs++;
}

bombRadius()
{
	for (x = 0; x < level.bombermanMaxX; x++)
	{
		for (y = 0; y < level.bombermanMaxY; y++)
		{
			wall = level.bombermanGrid[x][y];
			if (!wall isDestructible())
				continue;

			intersected = wall collisionIntersectRadius(self.origin, self.radius);
			if (intersected.size > 0)
				wall removeWall();
		}
	}
	self bombDamage();
}

bombDamage()
{
	players = level.bombermanPlayersInRoom;
	for (i = 0; i < players.size; i++)
	{
		if (!isDefined(players[i]) || players[i] == self.owner)
			continue;

		if (distance2D(players[i].origin, self.origin) <= self.radius)
			players[i] suicide();
	}
}

collisionIntersectRadius(pointA, radius)
{
	intersected = [];

	for (i = 0; i < self.collision.points.size; i++)
	{
		pointB = self.collision.points[i];
		if (distance2D(pointA, pointB) <= radius)
			intersected[intersected.size] = pointB;
	}
	return intersected;
}

createGrid(maxX, maxY)
{
	level.bombermanMaxX = maxX;
	level.bombermanMaxY = maxY;

	// Remove
	for (x = 0; x < level.bombermanGrid.size; x++)
	{
		for (y = 0; y < maxY; y++)
			level.bombermanGrid[x][y] removeWall();
	}
	level.bombermanGrid = [];

	// Create
	for (x = 0; x < maxX; x++)
	{
		level.bombermanGrid[x] = [];

		for (y = 0; y < maxY; y++)
		{
			origin = level.bombermanOrigin + (64 * x, 64 * y, 0);

			level.bombermanGrid[x][y] = spawnStruct();
			level.bombermanGrid[x][y] createWall(x, y);
		}
	}
}

createWall(x, y)
{
	self.active = true;
	self.origin = level.bombermanOrigin + (64 * x, 64 * y, 0);

	self.x = x;
	self.y = y;

	self.wh = spawnStruct();
	self.wh.x = 64;
	self.wh.y = 64;

	self.grid = spawnStruct();
	self.grid.x = x + 1;
	self.grid.y = y + 1;

	self.isSpawn = self isSpawn();
	self.isBorder = self isBorder();

	self.model = spawn("script_model", self.origin);
	self.model setModel("ch_crate64x64");
	if (self.isSpawn)
		self.model delete();

	self.collision = self createCollision();
}

createCollision()
{
	collision = spawnStruct();

	if (!self.isSpawn)
	{
		collision.entity = spawn("trigger_radius", self.origin, 0, self.wh.x, self.wh.y);
		collision.entity setContents(true);
		collision.entity.radius = self.wh.x;
	}

	points = [];
	points[0] = self.origin + (0, 0, 0);
	points[1] = self.origin + (self.wh.x, 0, 0);
	points[2] = self.origin + (0, self.wh.x, 0);
	points[3] = self.origin + (self.wh.x, self.wh.x, 0);

	collision.points = points;
	return collision;
}

removeCollision()
{
	if (isDefined(self.collision.entity))
		self.collision.entity delete();
}

removeWall()
{
	self.active = false;
	self removeCollision();

	if (isDefined(self.model))
		self.model delete();
}

getSpawns()
{
	spawns = [];
	for (x = 0; x < level.bombermanMaxX; x++)
	{
		for (y = 0; y < level.bombermanMaxY; y++)
		{
			if (level.bombermanGrid[x][y].isSpawn)
			{
				spawn = spawnStruct();
				spawn.origin = level.bombermanGrid[x][y].origin;
				spawn.angles = (0, 0, 0);

				spawns[spawns.size] = spawn;
			}
		}
	}
	return spawns;
}

playersAlive()
{
	count = 0;
	players = level.bombermanPlayersInRoom;
	for (i = 0; i < players.size; i++)
	{
		if (isDefined(players[i]) && players[i] isPlaying())
			count++;
	}
	return count;
}

isBorder()
{
	if (self.grid.x == 1 || self.grid.y == 1)
		return true;
	if (self.grid.x == level.bombermanMaxX || self.grid.y == level.bombermanMaxY)
		return true;
	return false;
}

isSpawn()
{
	if (self.grid.x == 2 && self.grid.y == level.bombermanMaxY - 1)
		return true;
	if (self.grid.x == level.bombermanMaxX - 1 && self.grid.y == level.bombermanMaxY - 1)
		return true;
	if (self.grid.x == 2 && self.grid.y == 2)
		return true;
	if (self.grid.x == level.bombermanMaxX - 1 && self.grid.y == 2)
		return true;
	return false;
}

isDestructible()
{
	return self.active && !self.isSpawn && !self.isBorder;
}

canStart()
{
	return level.minigames["bomberman"].queue.size >= 2;
}
