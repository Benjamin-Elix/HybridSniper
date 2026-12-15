// Oppdragsstedet for Veil's Lab.
// Spillet har en fast liste over hvilke skjermer som åpnes når man klikker på et oppdrag, og vår type står ikke der,
// så vi åpner vår egen skjerm her. Skyrangeren bruker TRAVEL_DAYS dager på å nå laboratoriet før oppdraget kan startes.
class XComGameState_MissionSite_VeilLab extends XComGameState_MissionSite config(HybridSniper);

var config int TRAVEL_DAYS;

var int LoreVersion;   // 2 = togoppdraget med ADVENT-kisten
var bool bTravelStarted;
var bool bArrived;
var TDateTime ArrivalTime;

var localized string strTravelTitle;
var localized string strTravelStarted;
var localized string strTravelRemaining;
var localized string strArrivedTitle;
var localized string strArrivedText;

function bool NeedsTravel()
{
	return default.TRAVEL_DAYS > 0 && !bArrived;
}

function int TravelDaysLeft()
{
	return Max(1, FCeil(float(class'X2StrategyGameRulesetDataStructures'.static.DifferenceInHours(ArrivalTime, GetCurrentTime())) / 24.0));
}

function MissionSelected()
{
	if (bTravelStarted && !bArrived)
	{
		ShowBanner(strTravelTitle, strTravelRemaining, TravelDaysLeft());
		return;
	}
	class'X2StrategyElement_HybridSniper'.static.HybridMissionPopup(self);
}

// Kalles når spilleren trykker på knappen i oppdragsskjermen: Skyrangeren drar, og er fremme om TRAVEL_DAYS dager
function StartTravel()
{
	local XComGameState NewGameState;
	local XComGameState_MissionSite_VeilLab NewSite;
	if (bTravelStarted)
		return;
	NewGameState = class'XComGameStateContext_ChangeContainer'.static.CreateChangeState("HybridSniper: Skyranger underveis");
	NewSite = XComGameState_MissionSite_VeilLab(NewGameState.ModifyStateObject(class'XComGameState_MissionSite_VeilLab', ObjectID));
	NewSite.bTravelStarted = true;
	NewSite.ArrivalTime = GetCurrentTime();
	class'X2StrategyGameRulesetDataStructures'.static.AddHours(NewSite.ArrivalTime, default.TRAVEL_DAYS * 24);
	`XCOMGAME.GameRuleset.SubmitGameState(NewGameState);
	ShowBanner(strTravelTitle, strTravelStarted, default.TRAVEL_DAYS);
	`log("HybridSniper: Skyrangeren er underveis, fremme om" @ default.TRAVEL_DAYS @ "dager",, 'HybridSniper');
}

static function ShowBanner(string Title, string Text, int Days)
{
	local XGParamTag ParamTag;
	ParamTag = XGParamTag(`XEXPANDCONTEXT.FindTag("XGParam"));
	ParamTag.IntValue0 = Days;
	if (`HQPRES != none)
		`HQPRES.NotifyBanner(Title, "", "", `XEXPAND.ExpandString(Text), eUIState_Good);
}

// Sjekkes jevnlig av kloden: når tiden er ute, er Skyrangeren fremme og oppdraget kan startes
function UpdateGameBoard()
{
	local XComGameState NewGameState;
	local XComGameState_MissionSite_VeilLab NewSite;
	local UIStrategyMap StrategyMap;

	super.UpdateGameBoard();
	if (!bTravelStarted || bArrived || !Available)
		return;
	if (!class'X2StrategyGameRulesetDataStructures'.static.LessThan(ArrivalTime, GetCurrentTime()))
		return;
	StrategyMap = `HQPRES.StrategyMap2D;
	if (StrategyMap == none || StrategyMap.m_eUIState == eSMS_Flight || `HQPRES.ScreenStack.IsCurrentClass(class'UIAlert'))
		return;

	NewGameState = class'XComGameStateContext_ChangeContainer'.static.CreateChangeState("HybridSniper: Skyranger fremme");
	NewSite = XComGameState_MissionSite_VeilLab(NewGameState.ModifyStateObject(class'XComGameState_MissionSite_VeilLab', ObjectID));
	NewSite.bArrived = true;
	`XCOMGAME.GameRuleset.SubmitGameState(NewGameState);
	ShowBanner(strArrivedTitle, strArrivedText, 0);
	`log("HybridSniper: Skyrangeren er fremme ved laboratoriet",, 'HybridSniper');
	class'X2StrategyElement_HybridSniper'.static.HybridMissionPopup(NewSite);
}
