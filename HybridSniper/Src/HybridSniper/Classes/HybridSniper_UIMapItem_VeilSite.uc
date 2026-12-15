// Pinnen på kloden for Veil's Lab mens stedet skannes (samme oppførsel som en forsyningsslipp)
class HybridSniper_UIMapItem_VeilSite extends UIStrategyMapItem;

var UIScanButton ScanButton;

simulated function UIStrategyMapItem InitMapItem(out XComGameState_GeoscapeEntity Entity)
{
	super.InitMapItem(Entity);
	ScanButton = Spawn(class'UIScanButton', self).InitScanButton();
	ScanButton.SetButtonIcon("");
	ScanButton.SetDefaultDelegate(OnDefaultClicked);
	ScanButton.SetButtonType(eUIScanButtonType_Default);
	ScanButton.OnSizeRealized = OnButtonSizeRealized;
	return self;
}

simulated function OnButtonSizeRealized()
{
	ScanButton.SetX(-ScanButton.Width / 2.0);
}

function UpdateFromGeoscapeEntity(const out XComGameState_GeoscapeEntity GeoscapeEntity)
{
	local XComGameState_VeilLabSite Site;
	local int DaysRemaining;

	if (!bIsInited) return;
	super.UpdateFromGeoscapeEntity(GeoscapeEntity);

	if (IsAvengerLandedHere())
		ScanButton.Expand();
	else
		ScanButton.DefaultState();

	Site = GetSite();
	if (Site == none) return;
	DaysRemaining = Site.GetNumScanDaysRemaining();
	ScanButton.SetText(Site.GetDisplayName(), Site.strSiteInfo, string(DaysRemaining), class'UIUtilities_Text'.static.GetDaysString(DaysRemaining));
	ScanButton.AnimateIcon(`GAME.GetGeoscape().IsScanning() && IsAvengerLandedHere());
	ScanButton.SetScanMeter(Site.GetScanPercentComplete());
	ScanButton.Realize();
}

function OnDefaultClicked()
{
	GetSite().AttemptSelectionCheckInterruption();
}

simulated function XComGameState_VeilLabSite GetSite()
{
	return XComGameState_VeilLabSite(`XCOMHISTORY.GetGameStateForObjectID(GeoscapeEntityRef.ObjectID));
}

simulated function OnReceiveFocus()
{
	ScanButton.OnReceiveFocus();
}

simulated function OnLoseFocus()
{
	ScanButton.OnLoseFocus();
}

simulated function bool IsSelectable()
{
	return true;
}
