initEvents()
{
	level.events = [];
	level.menus = [];
	level.huds = [];
	level.loadings = [];

	event("connect", ::connect);
}

event(name, callback)
{
	if (!isDefined(level.events[name]))
		level.events[name] = [];

	index = level.events[name].size;
	level.events[name][index] = callback;
}

connect()
{
	self endon("connect");
	self endon("disconnect");

	self.huds = [];
	self.loadings = [];

	while (true)
	{
		self waittill("menuresponse", menu, response);

		if (!isDefined(menu) || !isDefined(level.menus[menu]))
			continue;

		for (i = 0; i < level.menus[menu].size; i++)
		{
			script = level.menus[menu][i];

			if (script.type == "response" && script.response == response)
				self thread [[script.callback]](response);
			if (script.type == "callback")
				self thread [[script.callback]](response);
			if (script.type == "multiple" && StartsWith(response, script.response))
				self thread [[script.callback]](strTok(response, ":"));
		}
	}
}

menu(name, response, callback)
{
	index = menu_new(name, response, callback);
	level.menus[name][index].type = "response";
}

menu_multiple(name, response, callback)
{
	index = menu_new(name, response, callback);
	level.menus[name][index].type = "multiple";
}

menu_callback(name, callback)
{
	index = menu_new(name, undefined, callback);
	level.menus[name][index].type = "callback";
}

menu_new(name, response, callback)
{
	if (!isDefined(level.menus[name]))
	{
		// The name of the responses without a menu, not one to spend a script menu on
		if (name != "-1")
			precacheMenu(name);
		level.menus[name] = [];
	}
	index = level.menus[name].size;

	level.menus[name][index] = spawnStruct();
	level.menus[name][index].name = name;
	level.menus[name][index].response = response;
	level.menus[name][index].callback = callback;
	return index;
}

eventEnd(map)
{
	level notify("end", map);
}

eventDamage(eInflictor, eAttacker, iDamage, iDFlags, sMeansOfDeath, sWeapon, vPoint, vDir, sHitLoc, psOffsetTime)
{
	// Players already have the "damage" callback but is only executed from engine damage
	self notify("damaged", eInflictor, eAttacker, iDamage, iDFlags, sMeansOfDeath, sWeapon, vPoint, vDir, sHitLoc, psOffsetTime);
}

eventSpawn(sync)
{
	self notify("spawned");
	if (isDefined(sync) && sync)
		self waittill("spawned_sync");
}

eventSpectator(sync)
{
	self notify("spectator");
	if (isDefined(sync) && sync)
		self waittill("spectator_sync");
}

setLoading(id, state)
{
	self.loadings[id] = state;
}

hasLoaded(id)
{
	return isDefined(self.loadings[id]) && !self.loadings[id];
}

loading(id)
{
	if (!isDefined(self.loadings))
		self.loadings = [];

	while (!self hasLoaded(id))
		wait 0.05;
}

critical(id)
{
	CriticalSection(id);
}

critical_enter(id)
{
	while (!EnterCriticalSection(id))
	{
		level.criticalWait = getTime();
		wait 0.05;
	}
}

critical_release(id)
{
	LeaveCriticalSection(id);
}

// A section nobody releases must not keep the server on this map. The limit stays above the 60 seconds
// a stalled database query takes to fail, so the saves waiting behind it are not lost. A section can be free for a
// moment between two of them.
waitCriticalSections()
{
	for (i = 0; i < 1500 && (!StatusCriticalSections() || getTime() - IfUndef(level.criticalWait, -1000) < 150); i++)
		wait 0.05;
}

AsyncWait(request)
{
	status = AsyncStatus(request);
	while (status == 0 || status == 1)
	{
		wait 0.05;
		status = AsyncStatus(request);
	}
	return status;
}

// Runs a request that stores something and returns if it did. What the database cancelled, for a deadlock or a lock that
// took too long, never happened and is sent again. After any other failure it may be stored: again would add it twice.
AsyncStore(request)
{
	for (i = 0; i < 3; i++)
	{
		SQL_Execute(request);
		if (AsyncWait(request) == 2)
			return true;
		if (!wasCancelled())
			return false;
	}
	return false;
}

// The error of the statement before. There is none on a new connection, after the old one was lost.
wasCancelled()
{
	request = SQL_Prepare("SHOW ERRORS");
	SQL_Execute(request);
	AsyncWait(request);
	error = SQL_FetchRowDict(request);
	SQL_Free(request);

	if (!isDefined(error))
		return false;
	code = ToInt(error["Code"]);
	return code == 1213 || code == 1205;
}

levelRestart(persist)
{
	game["ended"] = true;
	waitCriticalSections();

	map_restart(persist);
}

levelExit(persist)
{
	game["ended"] = true;
	waitCriticalSections();

	exitLevel(persist);
}
