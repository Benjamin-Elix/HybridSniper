// Stedet der Veil's Lab ligger. Fungerer som en forsyningsslipp: fly Avenger dit og skann i SCAN_DAYS dager.
// Når skanningen er ferdig, dukker selve oppdraget opp på samme sted.
class XComGameState_VeilLabSite extends XComGameState_ScanningSite config(HybridSniper);

var config int SCAN_DAYS;
var bool bActive;

var localized string strSiteName;
var localized string strSiteInfo;
var localized string strFoundTitle;
var localized string strFoundText;

function Activate(XComGameState_WorldRegion RegionState)
{
	local Vector2D L;
	Region = RegionState.GetReference();
	Continent = RegionState.GetContinent().GetReference();
	L = class'X2StrategyElement_HybridSniper'.static.MissionLocation(RegionState);
	Location.X = L.X;
	Location.Y = L.Y;
	bActive = true;
	bScanHasStarted = false;
	bScanPaused = false;
	SetScanHoursRemaining(default.SCAN_DAYS, default.SCAN_DAYS);
}

function string GetDisplayName()
{
	return strSiteName;
}

function bool CanBeScanned()
{
	return bActive;
}

function bool ShouldBeVisible()
{
	return bActive;
}

function class<UIStrategyMapItem> GetUIClass()
{
	return class'HybridSniper_UIMapItem_VeilSite';
}

function StaticMesh GetStaticMesh()
{
	return StaticMesh'UI_3D.Overwold_Final.GorillaOps';
}

// Klikk: fly dit hvis Avenger ikke allerede står der
protected function bool DisplaySelectionPrompt()
{
	local XComGameState_HeadquartersXCom XComHQ;
	XComHQ = class'UIUtilities_Strategy'.static.GetXComHQ();
	if (XComHQ.CurrentLocation != GetReference())
		return false;
	return true;
}

function UpdateGameBoard()
{
	local XComGameState NewGameState;
	local XComGameState_VeilLabSite NewSite;
	local XComGameState_MissionSite MissionState;
	local UIStrategyMap StrategyMap;
	local StateObjectReference NoRegion;

	if (!bActive || !IsScanComplete())
		return;
	StrategyMap = `HQPRES.StrategyMap2D;
	if (StrategyMap == none || StrategyMap.m_eUIState == eSMS_Flight || `HQPRES.ScreenStack.IsCurrentClass(class'UIAlert'))
		return;

	NewGameState = class'XComGameStateContext_ChangeContainer'.static.CreateChangeState("HybridSniper: laboratoriet funnet");
	NewSite = XComGameState_VeilLabSite(NewGameState.ModifyStateObject(class'XComGameState_VeilLabSite', ObjectID));
	NewSite.bActive = false;
	class'X2StrategyElement_HybridSniper'.static.SpawnHybridMission(NewGameState, NoRegion, Region);
	`XCOMGAME.GameRuleset.SubmitGameState(NewGameState);
	class'X2StrategyElement_HybridSniper'.static.RefreshMissionBar();
	`log("HybridSniper: skanning ferdig, oppdraget er klart",, 'HybridSniper');
	`HQPRES.NotifyBanner(strFoundTitle, "", "", strFoundText, eUIState_Good);

	foreach `XCOMHISTORY.IterateByClassType(class'XComGameState_MissionSite', MissionState)
	{
		if (MissionState.Source == 'MissionSource_HybridSniper' && MissionState.Available)
		{
			class'X2StrategyElement_HybridSniper'.static.HybridMissionPopup(MissionState);
			break;
		}
	}
}
