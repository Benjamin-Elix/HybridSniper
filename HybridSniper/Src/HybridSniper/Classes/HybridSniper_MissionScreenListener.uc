// Sjekker om Veil's Lab-oppdraget skal lages hver gang Avenger eller kloden vises
class HybridSniper_MissionScreenListener extends UIScreenListener;

event OnInit(UIScreen Screen)
{
	if (UIStrategyMap(Screen) != none || UIAvengerHUD(Screen) != none)
		class'X2StrategyElement_HybridSniper'.static.TrySpawn();
}

event OnReceiveFocus(UIScreen Screen)
{
	if (UIStrategyMap(Screen) != none)
		class'X2StrategyElement_HybridSniper'.static.TrySpawn();
}

defaultproperties
{
	ScreenClass = none;
}
