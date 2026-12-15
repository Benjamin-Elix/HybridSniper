// Oppdragsskjermen for Veil's Lab (bygger på skjermen for Supply Raid)
class HybridSniper_UIMission extends UIMission_SupplyRaid;

var localized string strTitleGreeble;
var localized string strMissionDesc;
var localized string strMissionHeader;
var localized string strInfoGreeble;
var localized string strSendSkyranger;

simulated function InitScreen(XComPlayerController InitController, UIMovie InitMovie, optional name InitName)
{
	FindMission('MissionSource_HybridSniper');
	super.InitScreen(InitController, InitMovie, InitName);
}

simulated function BuildMissionPanel()
{
	LibraryPanel.MC.BeginFunctionOp("UpdateSupplyRaidButtonBlade");
	LibraryPanel.MC.QueueString(strTitleGreeble);
	LibraryPanel.MC.QueueString(GetRaidDesc());
	LibraryPanel.MC.QueueString(NeedsTravel() ? strSendSkyranger : m_strLaunchMission);
	LibraryPanel.MC.QueueString(m_strIgnore);
	LibraryPanel.MC.EndOp();

	Button1.OnClickedDelegate = OnLaunchClicked;
	Button2.OnClickedDelegate = OnCancelClicked;
	Button3.Hide();
	ConfirmButton.Hide();
}

simulated function BuildOptionsPanel()
{
	LibraryPanel.MC.BeginFunctionOp("UpdateSupplyRaidInfoBlade");
	LibraryPanel.MC.QueueString(GetMissionImage());
	LibraryPanel.MC.QueueString(strMissionHeader);
	LibraryPanel.MC.QueueString(GetRegion().GetMyTemplate().DisplayName);
	LibraryPanel.MC.QueueString(GetOpName());
	LibraryPanel.MC.QueueString(m_strMissionObjective);
	LibraryPanel.MC.QueueString(GetObjectiveString());
	LibraryPanel.MC.QueueString(strInfoGreeble);
	LibraryPanel.MC.QueueString("");
	LibraryPanel.MC.QueueString("");
	LibraryPanel.MC.QueueString("");
	LibraryPanel.MC.QueueString("");
	LibraryPanel.MC.EndOp();
}

simulated function String GetRaidDesc()
{
	local XGParamTag ParamTag;
	ParamTag = XGParamTag(`XEXPANDCONTEXT.FindTag("XGParam"));
	ParamTag.StrValue0 = GetRegionName();
	return `XEXPAND.ExpandString(strMissionDesc);
}

function bool NeedsTravel()
{
	local XComGameState_MissionSite_VeilLab Site;
	Site = XComGameState_MissionSite_VeilLab(GetMission());
	return Site != none && Site.NeedsTravel();
}

// Første gang: send Skyrangeren (tar flere dager). Når den er fremme: start oppdraget som vanlig.
simulated function OnLaunchClicked(UIButton button)
{
	local XComGameState_MissionSite_VeilLab Site;
	Site = XComGameState_MissionSite_VeilLab(GetMission());
	if (Site != none && Site.NeedsTravel())
	{
		CloseScreen();
		Movie.Stack.PopUntilClass(class'UIStrategyMap');
		Site.StartTravel();
		return;
	}
	super.OnLaunchClicked(button);
}
