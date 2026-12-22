#include sr\sys\_file;
#include sr\sys\_events;
#include sr\utils\_common;

main()
{
	level.files["kz"] = fmt(PATH_Mod("sr/data/kz/%s.txt"), level.map);

	sr\core\_minigames::createMinigame("kz");

	level.kzPoints = [];
	level.kzPlayersInRoom = [];
	level.kzRandomPoints = [];
	level.kzWeapon = "m40a3_mp";
	level.kzWeaponMode = "rng";
	level.kzWeaponList = strTok("m40a3_mp,g3_reflex_mp,m1014_mp,m14_mp,ak47_mp,mp5_acog_mp,ak47_gl_mp,g36c_silencer_mp,m1014_grip_mp,mp5_mp,m60e4_mp,dragunov_mp,p90_acog_mp,rpg_mp,", ",");
	level.kzStarted = false;

	event("killed", ::onPlayerKilled);
	event("damage", ::onPlayerDamage);
	event("spawn", ::onSpawn);

	thread kz();
}

kz()
{
	level endon("end map");
	level endon("game over");
	level endon("intermission");

	load();

	while (true)
	{
		level.kzStarted = false;

		wait 1;
		if (!canStart())
			continue;

		level.kzPlayersInRoom = [];
		level.kzRandomPoints = [];

		gameRandomize();
		sendPlayers();
		watchGame();
	}
}

onSpawn()
{
	self endon("spawned");
	self endon("death");
	self endon("disconnect");

	if (!sr\core\_minigames::isInQueue("kz"))
		return;

	self waittill("speedrun");
	self.huds["speedrun"]["name"] setText("^1Kill Zone");
	self.huds["speedrun"]["row2"] setText(fmt("Health             ^2%d", self.health));
	self.huds["speedrun"]["row2"].label = level.texts["empty"];
	self.huds["speedrun"]["row3"] setText(fmt("K/D                    ^3%d/%d", self.kills, self.deaths));
	self.huds["speedrun"]["row3"].label = level.texts["empty"];
}

load()
{
	level.kzPoints = [];

	if (!FILE_Exists(level.files["kz"]))
		return;

	file = FILE_Open(level.files["kz"], "r+");

	while (true)
	{
		line = FILE_ReadLine(file);
		tkn = strTok(line, "/");

		if (IsNullOrEmpty(line) || tkn.size < 4)
			break;

		origin = (ToFloat(tkn[0]), ToFloat(tkn[1]), ToFloat(tkn[2]));
		angle = ToFloat(tkn[3]);

		point = spawnStruct();
		point.origin = origin;
		point.angles = (0, angle, 0);
		level.kzPoints[level.kzPoints.size] = point;
	}
	FILE_Close(file);
}

join()
{
	self sr\core\_minigames::addToQueue("kz");

	self message(fmt("%s ^7joined the killzone! [^6!killzone^7] [^1%d^7]",
		self.name, level.minigames["kz"].queue.size));
}

leave()
{
	playing = self isPlaying();
	level.kzPlayersInRoom = Remove(level.kzPlayersInRoom, self);
	self sr\core\_minigames::removeFromQueue("kz");
	self setClientDvar("cg_drawFriendlyNames", 1);
	self unlink();
	self sr\core\_teams::setTeam("allies");
	self.kzWon = false;
	self.teamKill = false;

	self pm("You left the killzone!");
	self suicide();
	self sr\core\_minigames::spawnAfterLeave(playing);
}

onPlayerDamage(eInflictor, eAttacker, iDamage, iDFlags, sMeansOfDeath, sWeapon, vPoint, vDir, sHitLoc, timeOffset)
{
	if (!self sr\core\_minigames::isInQueue("kz") || !level.kzStarted || !self isPlaying())
		return;

	self.huds["speedrun"]["row2"] setText(fmt("Health             ^2%d", self.health - iDamage));
}

onPlayerKilled(eInflictor, attacker, iDamage, sMeansOfDeath, sWeapon, vDir, sHitLoc, psOffsetTime, deathAnimDuration)
{
	if (!self sr\core\_minigames::isInQueue("kz") || !level.kzStarted)
		return;

	if (sMeansOfDeath != "MOD_SUICIDE")
	{
		deaths = self maps\mp\gametypes\_persistence::statGet("DEATHS");
		self maps\mp\gametypes\_persistence::statSet("DEATHS", deaths + 1);
		self.deaths++;
		self.pers["deaths"]++;
	}
	if (!isPlayer(attacker) || attacker == self)
		return;

	attacker.kzWon = true;
	attacker.kills++;
	attacker.pers["kills"]++;
	sr\core\_rank::processXpReward(sMeansOfDeath, attacker, self);

	if (attacker isPlaying())
	{
		text = fmt("K/D                    ^3%d/%d", attacker.kills, attacker.deaths);
		attacker.huds["speedrun"]["row3"] setText(text);
		attacker.time = sr\utils\_common::originToTime(getTime() - attacker.time.origin);
		attacker speedrun\huds\_speedrun::updateTime();
	}
}

setWeapon(weapon)
{
	picked = level.kzWeaponList[randomIntRange(0, level.kzWeaponList.size)];
	level.kzWeapon = Ternary(weapon == "rng", picked, weapon);
	level.kzWeaponMode = Ternary(weapon == "rng", "rng", "manual");
}

sendPlayers()
{
	foreachCall(level.minigames["kz"].queue, ::spawnPlayerInSpec);
	for (i = 0; i < level.kzPlayersInRoom.size; i++)
		level.kzPlayersInRoom[i] spawnPlayerInRoom(i);
}

spawnPlayerInRoom(spawnIndex)
{
	self endon("disconnect");

	self.teamKill = true;
	self.kzWon = false;
	self sr\core\_teams::setTeam("axis");

	self sr\core\_minigames::minigameSpawn(level.kzRandomPoints[spawnIndex]);
	self eventSpawn(true);
	self takeAllWeapons();
	self giveWeapon(level.kzWeapon);
	self giveMaxAmmo(level.kzWeapon);
	wait 0.05;
	self switchToWeapon(level.kzWeapon);
	self setClientDvar("cg_drawFriendlyNames", 0);
}

spawnPlayerInSpec()
{
	self endon("disconnect");
	self.teamKill = false;
	self sr\core\_teams::setSpectator();
	self thread sr\huds\_card::hud(level.kzPlayersInRoom[0], level.kzPlayersInRoom[1]);
}

watchGameTimer()
{
	level endon("kz ended");
	wait 120;
	level notify("kz ended");
}

watchGame()
{
	level endon("end map");
	level endon("game over");
	level endon("intermission");
	level notify("kz ended");
	level endon("kz ended");

	level.kzStarted = true;
	thread watchGameTimer();

	while (true)
	{
		wait 0.5;

		if (!Any(level.kzPlayersInRoom, ::isRoomEmpty))
			continue;

		level.kzStarted = false;
		level notify("kz ended");
	}
}

isRoomEmpty(player, index)
{
	return level.kzPlayersInRoom.size < 2 || !isDefined(player) || !player isPlaying();
}

gameRandomize()
{
	level endon("kz ended");

	r = 1;
	while (r % 2 == 1)
		r = randomIntRange(0, level.kzPoints.size);

	level.kzRandomPoints[0] = level.kzPoints[r];
	level.kzRandomPoints[1] = level.kzPoints[r + 1];
	level.kzPlayersInRoom = sr\core\_minigames::pickRandomPlayers("kz", 2);

	if (level.kzWeaponMode == "rng")
		setWeapon("rng");
}

canStart()
{
	if (level.minigames["kz"].queue.size < 2)
		return false;
	if (level.kzPoints.size <= 0)
	{
		iPrintLn("^1KZ ERROR: Kz points not found.");
		foreachThread(level.minigames["kz"].queue, ::leave);
		return false;
	}
	return true;
}
