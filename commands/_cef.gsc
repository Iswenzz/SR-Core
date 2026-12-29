#include sr\sys\_admins;
#include sr\sys\_events;
#include sr\sys\_http;
#include sr\utils\_common;

main()
{
	cmd("cef",        "owner",       ::cmd_CEF,             "Set the CEF URL");
	cmd("next",       "member",      ::cmd_Next,            "Skip to the next media");
	cmd("pause",      "member",      ::cmd_Pause,           "Pause the current media");
	cmd("playlist",   "member",      ::cmd_Playlist,        "Play a playlist");
	cmd("prev",       "member",      ::cmd_Prev,            "Go to the previous media");
	cmd("screen",     "member",      ::cmd_Screen,          "Spawn a screen");
	cmd("seek",       "member",      ::cmd_Seek,            "Seek to a position in the media");
	cmd("shorts",     "member",      ::cmd_Shorts,          "Start youtube shorts");
	cmd("tg_channel", "masteradmin", ::cmd_TelegramChannel, "Play a media from a Telegram channel");
	cmd("tg_video",   "masteradmin", ::cmd_TelegramVideo,   "Play a specific Telegram video");
	cmd("video",      "player",      ::cmd_Video,           "Play a video");
}

cmd_Screen(args)
{
	angles = self getPlayerAngles();
	model = spawn("script_model", self.origin + (0, 0, 100));
	model.targetname = "spawned_model";
	model.angles = (180, 180 + (90 + angles[1]), 0);
	model setModel("x_screen");
}

cmd_Video(args)
{
	if (args.size < 1)
		return self pm("Usage: !video <link or id>");

	room = level.dvar["seed"];
	id = getVideoId(args[0]);
	if (!isUrlToken(id))
		return self pm("^1Invalid video");
	ifEnded = Ternary(self.admin_role == "player", "&ifEnded=true", "");

	critical_enter("http");

	request = HTTP_Init();
	HTTP_Post(request, "", fmt("http://localhost:9000/api/youtube/video?room=%s&id=%s%s", room, id, ifEnded));
	AsyncWait(request);
	HTTP_Free(request);

	critical_release("http");
}

// The id in a YouTube or YouTube Music link, whose other parameters are left out. Without a link it is the id itself.
getVideoId(link)
{
	if (!isSubStr(link, "/"))
		return link;

	parts = strTok(link, "?&#");
	path = strTok(parts[0], "/");
	id = IfUndef(path[path.size - 1], "");
	for (i = 1; i < parts.size; i++)
	{
		if (StartsWith(parts[i], "v="))
			id = getSubStr(parts[i], 2);
	}
	// Playlists and channels have links too, but no video id.
	return Ternary(id.size == 11, id, "");
}

cmd_Shorts(args)
{
	room = level.dvar["seed"];
	keywords = StrJoin(args, ",");
	for (i = 0; i < args.size; i++)
	{
		if (!isUrlToken(args[i]))
			return self pm("^1Invalid keyword");
	}

	critical_enter("http");

	request = HTTP_Init();
	HTTP_Post(request, "", fmt("http://localhost:9000/api/youtube/shorts?room=%s&keywords=%s", room, keywords));
	AsyncWait(request);
	HTTP_Free(request);

	critical_release("http");
}

cmd_Playlist(args)
{
	if (args.size < 1)
		return self pm("Usage: !playlist <id> <?page>");

	room = level.dvar["seed"];
	id = args[0];
	page = IfUndef(args[1], "1");
	if (!isUrlToken(id) || !isUrlToken(page))
		return self pm("^1Invalid playlist");

	critical_enter("http");

	request = HTTP_Init();
	HTTP_Post(request, "", fmt("http://localhost:9000/api/youtube/playlist?room=%s&id=%s&page=%s", room, id, page));
	AsyncWait(request);
	HTTP_Free(request);

	critical_release("http");
}

cmd_TelegramChannel(args)
{
	if (args.size < 1)
		return self pm("Usage: !tg_channel <name> <?limit>");

	room = level.dvar["seed"];
	name = args[0];
	limit = IfUndef(args[1], "50");
	if (!isUrlToken(name) || !isUrlToken(limit))
		return self pm("^1Invalid channel");

	critical_enter("http");

	request = HTTP_Init();
	HTTP_Post(request, "", fmt("http://localhost:9000/api/telegram/channel?room=%s&name=%s&limit=%s", room, name, limit));
	AsyncWait(request);
	HTTP_Free(request);

	critical_release("http");
}

cmd_TelegramVideo(args)
{
	if (args.size < 1)
		return self pm("Usage: !tg_video <messageId>");

	room = level.dvar["seed"];
	messageId = args[0];
	if (!isUrlToken(messageId))
		return self pm("^1Invalid message id");

	critical_enter("http");

	request = HTTP_Init();
	HTTP_Post(request, "", fmt("http://localhost:9000/api/telegram/video?room=%s&messageId=%s", room, messageId));
	AsyncWait(request);
	HTTP_Free(request);

	critical_release("http");
}

cmd_Pause(args)
{
	critical_enter("http");

	room = level.dvar["seed"];

	request = HTTP_Init();
	HTTP_Post(request, "", fmt("http://localhost:9000/api/video/pause?room=%s", room));
	AsyncWait(request);
	HTTP_Free(request);

	critical_release("http");
}

cmd_Seek(args)
{
	if (args.size < 1)
		return self pm("Usage: !seek <time>");

	room = level.dvar["seed"];
	time = args[0];
	time = Replace(time, "+", "p");
	time = Replace(time, "-", "n");
	if (!isUrlToken(time))
		return self pm("^1Invalid time");

	critical_enter("http");

	request = HTTP_Init();
	HTTP_Post(request, "", fmt("http://localhost:9000/api/video/seek?room=%s&time=%s", room, time));
	AsyncWait(request);
	HTTP_Free(request);

	critical_release("http");
}

cmd_Next(args)
{
	critical_enter("http");

	room = level.dvar["seed"];

	request = HTTP_Init();
	HTTP_Post(request, "", fmt("http://localhost:9000/api/video/next?room=%s", room));
	AsyncWait(request);
	HTTP_Free(request);

	critical_release("http");
}

cmd_Prev(args)
{
	critical_enter("http");

	room = level.dvar["seed"];

	request = HTTP_Init();
	HTTP_Post(request, "", fmt("http://localhost:9000/api/video/prev?room=%s", room));
	AsyncWait(request);
	HTTP_Free(request);

	critical_release("http");
}

cmd_CEF(args)
{
	url = args[0];

	players = getAllPlayers();
	for (i = 0; i < players.size; i++)
		players[i] clientCmd(fmt("cef_url %s", url));
}
