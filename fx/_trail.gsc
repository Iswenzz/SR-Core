#include sr\sys\_events;
#include sr\utils\_common;

main()
{
	event("spawn", ::onSpawn);
}

// Registered when first used: there are 99 effects in all, and some maps take half of them.
play(item)
{
	effect = registerFx(item["effect"]);
	if (isDefined(effect))
		playFXOnTag(effect, self, "tag_origin");
}

onSpawn()
{
	self endon("spawned");
	self endon("death");
	self endon("disconnect");

	fx = self sr\core\_inventory::getEquipped("fx");
	if (!isDefined(fx))
		return;

	wait 0.05;
	self play(fx);
}
