#include sr\sys\_events;
#include sr\utils\_common;

end(map)
{
	eventEnd(map);
}

randomizeMaps(amount)
{
	maps = [];
	rotation = level.rotation;
	file = FILE_Open(level.files["rotation"], "a+");
	playedMaps = FILE_ReadLines(file);

	if (rotation.size < amount)
	{
		FILE_Close(file);
		return;
	}

	unplayed = [];
	for (i = 0; i < rotation.size; i++)
	{
		if (!Contains(playedMaps, rotation[i]))
			unplayed[unplayed.size] = rotation[i];
	}

	// No more new maps found, only reset when something was played or this would recurse forever
	if (unplayed.size < amount && playedMaps.size)
	{
		FILE_Close(file);
		FILE_Delete(level.files["rotation"]);
		return thread randomizeMaps(amount);
	}

	while (maps.size != amount)
	{
		picked = unplayed[randomInt(unplayed.size)];
		unplayed = Remove(unplayed, picked);

		maps[maps.size] = picked;
		FILE_WriteLine(file, picked);
	}
	FILE_Close(file);
	level.randomizedMaps = maps;
}

getRotation(includeCurrent)
{
	file = FILE_Open(level.files["maps"], "r");
	maps = FILE_ReadLines(file);
	FILE_Close(file);

	if (!includeCurrent)
		maps = Remove(maps, level.map);

	return Sort(maps);
}

// Custom maps have their own folder, the game's are in its zone.
isInstalled(map)
{
	if (!isUrlToken(map))
		return false;
	return FILE_Exists(fmt("usermaps/%s/%s.ff", map, map)) || FILE_Exists(fmt("zone/english/%s.ff", map));
}

addTime(minutes)
{
	level.time += minutes * 60;
	if (isDefined(level.huds["time"]))
		level.huds["time"] setTimer(level.time);
}
