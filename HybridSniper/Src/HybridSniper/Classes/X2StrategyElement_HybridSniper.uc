// Oppdraget der XCOM henter Hybrid Sniper fra Dr. Aleksander Veils skjulte laboratorium.
// Arver fra spillets egne oppdragskilder for å bruke hjelpefunksjonene deres (belønning, vanskelighetsgrad osv.).
class X2StrategyElement_HybridSniper extends X2StrategyElement_DefaultMissionSources config(HybridSniper);

var config name SPAWN_TECH;        // forskningen som låser opp oppdraget
var config int AMBUSH_DIFFICULTY;  // vanskelighetsgrad på overfallet (1 = lettest, 0 = som vanlige oppdrag)
var config int COVERT_DAYS;        // dager det hemmelige oppdraget tar før overfallet
var config bool MISSION_TEST;      // true = lag oppdraget selv om du allerede har rifla (bare for testing)

var localized string strMissionAppearedTitle;
var localized string strMissionAppearedText;
var localized string strPinLabel;
var localized string strOpName;
var localized string strFlavor;
var localized string strCAName;
var localized string strCAPre;
var localized string strCAPost;
var localized string strCAObjective;
var localized string strCARisk;
var localized string strCAReward;
var localized string strCAAvailableTitle;
var localized string strCAAvailableText;

static function array<X2DataTemplate> CreateTemplates()
{
	local array<X2DataTemplate> Templates;
	Templates.AddItem(CreateHybridMissionSource());
	Templates.AddItem(CreateHybridReward());
	Templates.AddItem(CreateHybridCovertAction());
	Templates.AddItem(CreateHybridNarrative());
	Templates.AddItem(CreateHybridRisk());
	Templates.AddItem(CreateHybridLeadReward());
	return Templates;
}

static function X2DataTemplate CreateHybridMissionSource()
{
	local X2MissionSourceTemplate Template;

	`CREATE_X2TEMPLATE(class'X2MissionSourceTemplate', Template, 'MissionSource_HybridSniper');
	Template.bIncreasesForceLevel = false;
	Template.bShowRewardOnPin = true;
	Template.DifficultyValue = 2;
	Template.OnSuccessFn = HybridOnSuccess;
	Template.OnFailureFn = HybridOnFailure;
	Template.OverworldMeshPath = "UI_3D.Overwold_Final.GorillaOps";
	Template.MissionImage = "img:///UILibrary_StrategyImages.X2StrategyMap.Alert_Guerrilla_Ops";
	Template.GetMissionDifficultyFn = GetMissionDifficultyFromMonth;
	Template.WasMissionSuccessfulFn = OneStrategyObjectiveCompleted;
	Template.MissionPopupFn = HybridMissionPopup;
	Template.MissionPinLabel = default.strPinLabel;
	Template.BattleOpName = default.strOpName;
	Template.MissionFlavorText = default.strFlavor;
	return Template;
}

static function X2DataTemplate CreateHybridReward()
{
	local X2RewardTemplate Template;

	`CREATE_X2Reward_TEMPLATE(Template, 'Reward_HybridSniper');
	Template.rewardObjectTemplateName = 'HybridSniper';
	Template.GenerateRewardFn = class'X2StrategyElement_DefaultRewards'.static.GenerateItemReward;
	Template.SetRewardFn = class'X2StrategyElement_DefaultRewards'.static.SetItemReward;
	Template.GiveRewardFn = class'X2StrategyElement_DefaultRewards'.static.GiveItemReward;
	Template.GetRewardStringFn = class'X2StrategyElement_DefaultRewards'.static.GetItemRewardString;
	Template.GetRewardImageFn = class'X2StrategyElement_DefaultRewards'.static.GetItemRewardImage;
	Template.GetRewardIconFn = class'X2StrategyElement_DefaultRewards'.static.GetGenericRewardIcon;
	Template.RewardPopupFn = class'X2StrategyElement_DefaultRewards'.static.ItemRewardPopup;
	return Template;
}

static function HybridOnSuccess(XComGameState NewGameState, XComGameState_MissionSite MissionState)
{
	GiveRewards(NewGameState, MissionState);
	MissionState.RemoveEntity(NewGameState);
	`log("HybridSniper: oppdraget fullført, rifla er hentet",, 'HybridSniper');
}

// Mislyktes: ADVENT flytter rifla. Et nytt oppdrag dukker opp i en annen region.
static function HybridOnFailure(XComGameState NewGameState, XComGameState_MissionSite MissionState)
{
	local StateObjectReference OldRegion;
	OldRegion = MissionState.Region;
	MissionState.RemoveEntity(NewGameState);
	SpawnHybridMission(NewGameState, OldRegion);
	`log("HybridSniper: oppdraget mislyktes, nytt oppdrag laget",, 'HybridSniper');
}

static function HybridMissionPopup(optional XComGameState_MissionSite MissionState)
{
	local HybridSniper_UIMission Screen;
	if (`HQPRES == none || `HQPRES.ScreenStack.GetCurrentScreen().IsA('HybridSniper_UIMission'))
		return;
	Screen = `HQPRES.Spawn(class'HybridSniper_UIMission', `HQPRES);
	if (MissionState != none)
		Screen.MissionRef = MissionState.GetReference();
	`HQPRES.ScreenStack.Push(Screen);
	if (`GAME.GetGeoscape().IsScanning())
		`HQPRES.StrategyMap2D.ToggleScan();
}

// ---------------------------------------------------------------------------------------
// Når skal oppdraget lages?

static function bool MissionExists()
{
	local XComGameState_MissionSite MissionState;
	foreach `XCOMHISTORY.IterateByClassType(class'XComGameState_MissionSite', MissionState)
	{
		if (MissionState.Source == 'MissionSource_HybridSniper' && MissionState.Available)
			return true;
	}
	return false;
}

// Har spilleren rifla (på lager eller hos en soldat)?
static function bool PlayerHasRifle()
{
	local XComGameStateHistory History;
	local XComGameState_HeadquartersXCom XComHQ;
	local XComGameState_Item Item;
	local XComGameState_Unit Unit;
	local StateObjectReference Ref;
	local array<XComGameState_Item> Inv;

	History = `XCOMHISTORY;
	XComHQ = XComGameState_HeadquartersXCom(History.GetSingleGameStateObjectForClass(class'XComGameState_HeadquartersXCom'));
	if (XComHQ == none)
		return false;
	foreach XComHQ.Inventory(Ref)
	{
		Item = XComGameState_Item(History.GetGameStateForObjectID(Ref.ObjectID));
		if (Item != none && Item.GetMyTemplateName() == 'HybridSniper')
			return true;
	}
	foreach XComHQ.Crew(Ref)
	{
		Unit = XComGameState_Unit(History.GetGameStateForObjectID(Ref.ObjectID));
		if (Unit == none || !Unit.IsSoldier())
			continue;
		Inv = Unit.GetAllInventoryItems(, true);
		foreach Inv(Item)
			if (Item.GetMyTemplateName() == 'HybridSniper')
				return true;
	}
	return false;
}

static function bool ShouldSpawn()
{
	local XComGameState_HeadquartersXCom XComHQ;
	XComHQ = XComGameState_HeadquartersXCom(`XCOMHISTORY.GetSingleGameStateObjectForClass(class'XComGameState_HeadquartersXCom'));
	if (XComHQ == none || MissionExists() || SiteActive())
		return false;
	`log("HybridSniper: oppdragssjekk test=" $ default.MISSION_TEST @ "forsket=" $ XComHQ.IsTechResearched(default.SPAWN_TECH) @ "har rifle=" $ PlayerHasRifle(),, 'HybridSniper');
	if (default.MISSION_TEST)
		return true;
	return XComHQ.IsTechResearched(default.SPAWN_TECH) && !PlayerHasRifle();
}

static function TrySpawn()
{
	local XComGameState NewGameState;
	local XComGameState_ResistanceFaction Faction, Pick;
	local X2CovertActionTemplate ActionTemplate;
	local array<name> Exclusion;

	CleanupOldFlow();
	CheckRewardPopup();
	if (!IsHybridLeadAvailable() || CovertActionExists())
		return;
	ActionTemplate = X2CovertActionTemplate(class'X2StrategyElementTemplateManager'.static.GetStrategyElementTemplateManager().FindStrategyElementTemplate('CovertAction_HybridSniper'));
	if (ActionTemplate == none)
		return;
	foreach `XCOMHISTORY.IterateByClassType(class'XComGameState_ResistanceFaction', Faction)
	{
		if (Faction.bMetXCom)
		{
			Pick = Faction;
			break;
		}
	}
	if (Pick == none)
	{
		`log("HybridSniper: ingen fraksjon er møtt ennå, hemmelig oppdrag venter",, 'HybridSniper');
		return;
	}
	NewGameState = class'XComGameStateContext_ChangeContainer'.static.CreateChangeState("HybridSniper: nytt hemmelig oppdrag");
	Pick = XComGameState_ResistanceFaction(NewGameState.ModifyStateObject(class'XComGameState_ResistanceFaction', Pick.ObjectID));
	Pick.AddCovertAction(NewGameState, ActionTemplate, Exclusion);
	`XCOMGAME.GameRuleset.SubmitGameState(NewGameState);
	`log("HybridSniper: hemmelig oppdrag lagt til hos" @ Pick.GetMyTemplateName(),, 'HybridSniper');
}

// ---------------------------------------------------------------------------------------
// Hemmelig oppdrag (Covert Action): soldatene følger Veils GPS-signal. De blir alltid overfalt,
// og må selv hente rifla fra ADVENT-kisten og komme seg ut.

static function X2DataTemplate CreateHybridCovertAction()
{
	local X2CovertActionTemplate Template;
	local CovertActionSlot Slot;
	local int i;

	`CREATE_X2TEMPLATE(class'X2CovertActionTemplate', Template, 'CovertAction_HybridSniper');
	Template.ChooseLocationFn = class'X2StrategyElement_DefaultCovertActions'.static.ChooseRandomContactedRegion;
	Template.OverworldMeshPath = "UI_3D.Overwold_Final.CovertAction";
	Template.Narratives.AddItem('CovertActionNarrative_HybridSniper');

	Slot.StaffSlot = 'CovertActionSoldierStaffSlot';
	Slot.Rewards.AddItem('Reward_StatBoostAim');
	Slot.Rewards.AddItem('Reward_StatBoostWill');
	Slot.Rewards.AddItem('Reward_StatBoostHP');
	Template.Slots.AddItem(Slot);
	Template.Slots.AddItem(Slot);
	Template.Slots.AddItem(Slot);

	Template.Risks.AddItem('CovertActionRisk_HybridAmbush');
	Template.Rewards.AddItem('Reward_HybridLead');
	Template.bForceCreation = true;
	Template.bDisplayRequiresAvailable = true;
	Template.bUseRewardImage = true;
	Template.ActionObjective = default.strCAObjective;
	for (i = 0; i < 4; i++)
	{
		Template.MinActionHours.AddItem(default.COVERT_DAYS * 24);
		Template.MaxActionHours.AddItem(default.COVERT_DAYS * 24);
	}
	return Template;
}

static function X2DataTemplate CreateHybridNarrative()
{
	local X2CovertActionNarrativeTemplate Template;
	`CREATE_X2TEMPLATE(class'X2CovertActionNarrativeTemplate', Template, 'CovertActionNarrative_HybridSniper');
	Template.ActionName = default.strCAName;
	Template.ActionPreNarrative = default.strCAPre;
	Template.ActionPostNarrative = default.strCAPost;
	return Template;
}

// Overfallet skjer alltid (100 %)
static function X2DataTemplate CreateHybridRisk()
{
	local X2CovertActionRiskTemplate Template;
	`CREATE_X2TEMPLATE(class'X2CovertActionRiskTemplate', Template, 'CovertActionRisk_HybridAmbush');
	Template.MinChanceToOccur = 100;
	Template.MaxChanceToOccur = 100;
	Template.RiskName = default.strCARisk;
	Template.ApplyRiskFn = CreateHybridAmbush;
	Template.bBlockOtherRisks = true;
	return Template;
}

// Det som vises som belønning på det hemmelige oppdraget. Selve rifla får man ved å fullføre overfallsoppdraget.
static function X2DataTemplate CreateHybridLeadReward()
{
	local X2RewardTemplate Template;
	`CREATE_X2Reward_TEMPLATE(Template, 'Reward_HybridLead');
	Template.IsRewardAvailableFn = IsHybridLeadAvailable;
	Template.GiveRewardFn = GiveLeadNothing;
	Template.GetRewardStringFn = GetLeadString;
	Template.GetRewardPreviewStringFn = GetLeadString;
	Template.GetRewardDetailsStringFn = GetLeadString;
	Template.GetRewardImageFn = GetLeadImage;
	Template.GetRewardIconFn = class'X2StrategyElement_DefaultRewards'.static.GetGenericRewardIcon;
	return Template;
}

static function bool IsHybridLeadAvailable(optional XComGameState NewGameState, optional StateObjectReference AuxRef)
{
	local XComGameState_HeadquartersXCom XComHQ;
	XComHQ = XComGameState_HeadquartersXCom(`XCOMHISTORY.GetSingleGameStateObjectForClass(class'XComGameState_HeadquartersXCom', true));
	if (XComHQ == none)
		return false;
	if (default.MISSION_TEST)
		return true;
	return XComHQ.IsTechResearched(default.SPAWN_TECH) && !PlayerHasRifle();
}

static function GiveLeadNothing(XComGameState NewGameState, XComGameState_Reward RewardState, optional StateObjectReference AuxRef, optional bool bOrder = false, optional int OrderHours = -1)
{
}

static function string GetLeadString(XComGameState_Reward RewardState)
{
	return default.strCAReward;
}

static function string GetLeadImage(XComGameState_Reward RewardState)
{
	// Bildet med sikte, kolbe og magasin hvis det er lagt inn i pakken, ellers bare grunnrifla
	if (Texture2D(DynamicLoadObject("HybridSniperContent.UI.HY_Inv_Full", class'Texture2D', true)) != none)
		return "img:///HybridSniperContent.UI.HY_Inv_Full";
	return "img:///HybridSniperContent.UI.HY_Inv_Base";
}

// Finnes det hemmelige oppdraget allerede (ikke fullført), eller venter et overfall?
static function bool CovertActionExists()
{
	local XComGameState_CovertAction Action;
	local XComGameState_HeadquartersXCom XComHQ;
	XComHQ = XComGameState_HeadquartersXCom(`XCOMHISTORY.GetSingleGameStateObjectForClass(class'XComGameState_HeadquartersXCom', true));
	if (XComHQ != none && XComHQ.bWaitingForChosenAmbush)
		return true;
	foreach `XCOMHISTORY.IterateByClassType(class'XComGameState_CovertAction', Action)
		if (Action.GetMyTemplateName() == 'CovertAction_HybridSniper' && !Action.bCompleted)
			return true;
	return false;
}

// Overfallet: spillets eget overfallsoppdrag, men med vårt togoppdrag og rifla som belønning
static function CreateHybridAmbush(XComGameState NewGameState, XComGameState_CovertAction ActionState, optional StateObjectReference TargetRef)
{
	local XComGameState_MissionSiteChosenAmbush MissionState;
	local XComGameState_WorldRegion RegionState;
	local XComGameState_Reward RewardState;
	local X2StrategyElementTemplateManager StratMgr;
	local X2RewardTemplate RewardTemplate;
	local X2MissionSourceTemplate MissionSource;
	local array<XComGameState_Reward> MissionRewards;

	StratMgr = class'X2StrategyElementTemplateManager'.static.GetStrategyElementTemplateManager();
	RestoreSquadGear(NewGameState, ActionState);
	ActionState.bAmbushed = true;
	ActionState.bNeedsAmbushPopup = true;
	RegionState = ActionState.GetWorldRegion();

	RewardTemplate = X2RewardTemplate(StratMgr.FindStrategyElementTemplate('Reward_HybridSniper'));
	RewardState = RewardTemplate.CreateInstanceFromTemplate(NewGameState);
	RewardState.GenerateReward(NewGameState, , RegionState.GetReference());
	MissionRewards.AddItem(RewardState);

	MissionSource = X2MissionSourceTemplate(StratMgr.FindStrategyElementTemplate('MissionSource_ChosenAmbush'));
	MissionState = XComGameState_MissionSiteChosenAmbush(NewGameState.CreateNewStateObject(class'XComGameState_MissionSiteChosenAmbush'));
	MissionState.CovertActionRef = ActionState.GetReference();
	MissionState.BuildMission(MissionSource, RegionState.GetRandom2DLocationInRegion(), RegionState.GetReference(), MissionRewards, true);
	MissionState.ResistanceFaction = ActionState.Faction;
	MarkRewardPending(NewGameState);
	// Kartet og oppsettet er valgt fra vår egen oppdragstype. Merk det nå som spillets egen togtype,
	// slik at spillet plasserer den vanlige ADVENT-kisten akkurat som i et vanlig togoppdrag.
	`log("HybridSniper: valgt oppdrag=" $ MissionState.GeneratedMission.Mission.MissionName @ "kart=" $ MissionState.GeneratedMission.Plot.MapName @ "gjenstand=" $ MissionState.GeneratedMission.MissionQuestItemTemplate,, 'HybridSniper');
	if (MissionState.GeneratedMission.Mission.MissionName == 'HybridVeilLab')
		MissionState.GeneratedMission.Mission.sType = "Recover_Train";
	MissionState.ManualDifficultySetting = default.AMBUSH_DIFFICULTY;   // lav = færre fiender
	`log("HybridSniper: overfall laget i" @ RegionState.GetMyTemplate().DisplayName @ "oppdragstype=" $ MissionState.GeneratedMission.Mission.sType,, 'HybridSniper');
}

// Antall Hybrid Sniper-rifler XCOM eier (lager + soldater)
static function int CountRifles()
{
	local XComGameStateHistory History;
	local XComGameState_HeadquartersXCom XComHQ;
	local XComGameState_Item Item;
	local XComGameState_Unit Unit;
	local StateObjectReference Ref;
	local array<XComGameState_Item> Inv;
	local int N;

	History = `XCOMHISTORY;
	XComHQ = XComGameState_HeadquartersXCom(History.GetSingleGameStateObjectForClass(class'XComGameState_HeadquartersXCom', true));
	if (XComHQ == none)
		return 0;
	foreach XComHQ.Inventory(Ref)
	{
		Item = XComGameState_Item(History.GetGameStateForObjectID(Ref.ObjectID));
		if (Item != none && Item.GetMyTemplateName() == 'HybridSniper')
			N += Max(1, Item.Quantity);
	}
	foreach XComHQ.Crew(Ref)
	{
		Unit = XComGameState_Unit(History.GetGameStateForObjectID(Ref.ObjectID));
		if (Unit == none || !Unit.IsSoldier())
			continue;
		Inv = Unit.GetAllInventoryItems(, true);
		foreach Inv(Item)
			if (Item.GetMyTemplateName() == 'HybridSniper')
				N++;
	}
	return N;
}

static function MarkRewardPending(XComGameState NewGameState)
{
	local XComGameState_HybridSniperInfo Info, Existing;
	foreach `XCOMHISTORY.IterateByClassType(class'XComGameState_HybridSniperInfo', Existing)
		break;
	if (Existing != none)
		Info = XComGameState_HybridSniperInfo(NewGameState.ModifyStateObject(class'XComGameState_HybridSniperInfo', Existing.ObjectID));
	else
		Info = XComGameState_HybridSniperInfo(NewGameState.CreateNewStateObject(class'XComGameState_HybridSniperInfo'));
	Info.bPendingReward = true;
	Info.RiflesBefore = CountRifles();
}

// Tilbake på Avenger etter overfallet: vis at rifla er hentet (spillet viser ikke belønning etter overfall selv)
static function CheckRewardPopup()
{
	local XComGameState_HybridSniperInfo Info;
	local XComGameState_HeadquartersXCom XComHQ;
	local XComGameState NewGameState;
	local X2ItemTemplate ItemTemplate;
	local int Now;

	foreach `XCOMHISTORY.IterateByClassType(class'XComGameState_HybridSniperInfo', Info)
		break;
	if (Info == none || !Info.bPendingReward || `HQPRES == none)
		return;
	XComHQ = XComGameState_HeadquartersXCom(`XCOMHISTORY.GetSingleGameStateObjectForClass(class'XComGameState_HeadquartersXCom', true));
	if (XComHQ == none || XComHQ.bWaitingForChosenAmbush)
		return;
	Now = CountRifles();
	`log("HybridSniper: overfallet er over, rifler foer=" $ Info.RiflesBefore @ "naa=" $ Now,, 'HybridSniper');
	NewGameState = class'XComGameStateContext_ChangeContainer'.static.CreateChangeState("HybridSniper: belønning vist");
	Info = XComGameState_HybridSniperInfo(NewGameState.ModifyStateObject(class'XComGameState_HybridSniperInfo', Info.ObjectID));
	Info.bPendingReward = false;
	`XCOMGAME.GameRuleset.SubmitGameState(NewGameState);
	if (Now > Info.RiflesBefore)
	{
		// Meldingen bruker gjenstanden fra kisten, som har bildet av rifla med alle delene
		ItemTemplate = class'X2ItemTemplateManager'.static.GetItemTemplateManager().FindItemTemplate('HybridSniperQuestCase');
		if (ItemTemplate == none)
			ItemTemplate = class'X2ItemTemplateManager'.static.GetItemTemplateManager().FindItemTemplate('HybridSniper');
		if (ItemTemplate != none)
			`HQPRES.UIItemReceived(ItemTemplate);
	}
}

// Spillet tar utstyret fra soldater på hemmelige oppdrag når det ikke kjenner igjen overfallsrisikoen (vår har eget navn).
// Da mister de også hackeutstyret og kan ikke åpne kisten. Gi dem utstyret tilbake før overfallet.
static function RestoreSquadGear(XComGameState NewGameState, XComGameState_CovertAction ActionState)
{
	local XComGameState_StaffSlot SlotState;
	local XComGameState_Unit Unit;
	local XComGameState_Item Pad;
	local X2ItemTemplate PadTemplate;
	local int idx;

	PadTemplate = class'X2ItemTemplateManager'.static.GetItemTemplateManager().FindItemTemplate('XPad');
	for (idx = 0; idx < ActionState.StaffSlots.Length; idx++)
	{
		SlotState = ActionState.GetStaffSlot(idx);
		if (SlotState == none || !SlotState.IsSoldierSlot() || !SlotState.IsSlotFilled())
			continue;
		Unit = XComGameState_Unit(NewGameState.ModifyStateObject(class'XComGameState_Unit', SlotState.GetAssignedStaffRef().ObjectID));
		if (Unit == none)
			continue;
		Unit.EquipOldItems(NewGameState);
		if (PadTemplate != none && !Unit.HasItemOfTemplateType('XPad', NewGameState))
		{
			Pad = PadTemplate.CreateInstanceFromTemplate(NewGameState);
			if (!Unit.AddItemToInventory(Pad, eInvSlot_Utility, NewGameState))
				`log("HybridSniper: fikk ikke gitt hackeutstyr til" @ Unit.GetFullName(),, 'HybridSniper');
		}
		`log("HybridSniper: utstyr gitt tilbake til" @ Unit.GetFullName() @ "hackeutstyr=" $ Unit.HasItemOfTemplateType('XPad', NewGameState),, 'HybridSniper');
	}
}

// Rydder bort det gamle opplegget (skannested og eget oppdrag på kloden) fra lagringer som har det
static function CleanupOldFlow()
{
	local XComGameState_MissionSite MissionState;
	local XComGameState_VeilLabSite Site;
	local XComGameState NewGameState;
	local array<int> OldMissions, OldSites;
	local int ID;

	foreach `XCOMHISTORY.IterateByClassType(class'XComGameState_MissionSite', MissionState)
		if (MissionState.Source == 'MissionSource_HybridSniper' && MissionState.Available)
			OldMissions.AddItem(MissionState.ObjectID);
	foreach `XCOMHISTORY.IterateByClassType(class'XComGameState_VeilLabSite', Site)
		if (Site.bActive)
			OldSites.AddItem(Site.ObjectID);
	if (OldMissions.Length == 0 && OldSites.Length == 0)
		return;
	NewGameState = class'XComGameStateContext_ChangeContainer'.static.CreateChangeState("HybridSniper: rydd gammelt oppdrag");
	foreach OldMissions(ID)
	{
		MissionState = XComGameState_MissionSite(NewGameState.ModifyStateObject(class'XComGameState_MissionSite', ID));
		MissionState.RemoveEntity(NewGameState);
	}
	foreach OldSites(ID)
	{
		Site = XComGameState_VeilLabSite(NewGameState.ModifyStateObject(class'XComGameState_VeilLabSite', ID));
		Site.bActive = false;
	}
	`XCOMGAME.GameRuleset.SubmitGameState(NewGameState);
	RefreshMissionBar();
	`log("HybridSniper: gammelt oppdrag/skannested fjernet",, 'HybridSniper');
}

// Oppdaterer raden med oppdrag og skannesteder nederst på kloden
static function RefreshMissionBar()
{
	local UIStrategyMap Map;
	if (`HQPRES == none)
		return;
	Map = UIStrategyMap(`HQPRES.ScreenStack.GetScreen(class'UIStrategyMap'));
	if (Map != none)
		Map.UpdateMissions();
}

static function bool SiteActive()
{
	local XComGameState_VeilLabSite Site;
	foreach `XCOMHISTORY.IterateByClassType(class'XComGameState_VeilLabSite', Site)
		if (Site.bActive)
			return true;
	return false;
}

// Lager stedet som må skannes (i en region med kontakt). Oppdraget kommer når skanningen er ferdig.
static function bool SpawnSite(XComGameState NewGameState)
{
	local XComGameState_VeilLabSite Site, Existing;
	local XComGameState_WorldRegion Region;
	local array<XComGameState_WorldRegion> Contacted, All;

	foreach `XCOMHISTORY.IterateByClassType(class'XComGameState_WorldRegion', Region)
	{
		All.AddItem(Region);
		if (Region.HaveMadeContact())
			Contacted.AddItem(Region);
	}
	if (Contacted.Length > 0)
		Region = Contacted[`SYNC_RAND_STATIC(Contacted.Length)];
	else if (All.Length > 0)
		Region = All[`SYNC_RAND_STATIC(All.Length)];
	else
		return false;

	foreach `XCOMHISTORY.IterateByClassType(class'XComGameState_VeilLabSite', Existing)
		break;
	if (Existing != none)
		Site = XComGameState_VeilLabSite(NewGameState.ModifyStateObject(class'XComGameState_VeilLabSite', Existing.ObjectID));
	else
		Site = XComGameState_VeilLabSite(NewGameState.CreateNewStateObject(class'XComGameState_VeilLabSite'));
	Site.Activate(Region);
	`log("HybridSniper: skannested laget i" @ Region.GetMyTemplate().DisplayName,, 'HybridSniper');
	return true;
}

// Et punkt litt ved siden av regionens sentrum (krever ikke at kloden er åpen)
static function Vector2D MissionLocation(XComGameState_WorldRegion Region)
{
	local Vector2D L;
	L = Region.Get2DLocation();
	L.X += 0.018;
	L.Y += 0.012;
	return L;
}

// Oppdrag laget før klikk-fiksen er av den gamle typen og kan ikke åpnes: fjern dem (et nytt lages rett etterpå)
static function ReplaceOldMissions()
{
	local XComGameState_MissionSite MissionState;
	local XComGameState_MissionSite_VeilLab Veil;
	local XComGameState NewGameState;
	local array<int> Old;
	local StateObjectReference NoRegion, OldRegion;
	local int ID;
	foreach `XCOMHISTORY.IterateByClassType(class'XComGameState_MissionSite', MissionState)
	{
		if (MissionState.Source != 'MissionSource_HybridSniper' || !MissionState.Available)
			continue;
		Veil = XComGameState_MissionSite_VeilLab(MissionState);
		if (Veil == none || Veil.LoreVersion < 2)
			Old.AddItem(MissionState.ObjectID);
	}
	foreach Old(ID)
	{
		// Gammel versjon (småbyen): bytt den ut med togoppdraget på samme sted
		NewGameState = class'XComGameStateContext_ChangeContainer'.static.CreateChangeState("HybridSniper: bytt ut gammelt oppdrag");
		MissionState = XComGameState_MissionSite(NewGameState.ModifyStateObject(class'XComGameState_MissionSite', ID));
		OldRegion = MissionState.Region;
		MissionState.RemoveEntity(NewGameState);
		SpawnHybridMission(NewGameState, NoRegion, OldRegion);
		`XCOMGAME.GameRuleset.SubmitGameState(NewGameState);
		RefreshMissionBar();
		`log("HybridSniper: gammelt oppdrag byttet ut med togoppdraget",, 'HybridSniper');
	}
}

// Flytter et oppdrag som har havnet langt utenfor regionen sin (f.eks. ute i havet)
static function FixMissionLocation()
{
	local XComGameState NewGameState;
	local XComGameState_MissionSite MissionState;
	local XComGameState_WorldRegion Region;
	local Vector2D L, C;
	foreach `XCOMHISTORY.IterateByClassType(class'XComGameState_MissionSite', MissionState)
	{
		if (MissionState.Source != 'MissionSource_HybridSniper' || !MissionState.Available)
			continue;
		Region = XComGameState_WorldRegion(`XCOMHISTORY.GetGameStateForObjectID(MissionState.Region.ObjectID));
		if (Region == none)
			continue;
		L = MissionState.Get2DLocation(); C = Region.Get2DLocation();
		if (Abs(L.X - C.X) < 0.12 && Abs(L.Y - C.Y) < 0.12)
			continue;
		NewGameState = class'XComGameStateContext_ChangeContainer'.static.CreateChangeState("HybridSniper: flytt oppdrag");
		MissionState = XComGameState_MissionSite(NewGameState.ModifyStateObject(class'XComGameState_MissionSite', MissionState.ObjectID));
		L = MissionLocation(Region);
		MissionState.Location.X = L.X;
		MissionState.Location.Y = L.Y;
		`XCOMGAME.GameRuleset.SubmitGameState(NewGameState);
		`log("HybridSniper: oppdraget flyttet til" @ Region.GetMyTemplate().DisplayName,, 'HybridSniper');
	}
}

// Velger en region (helst en med kontakt, og ikke AvoidRegion) og lager oppdraget der
static function bool SpawnHybridMission(XComGameState NewGameState, StateObjectReference AvoidRegion, optional StateObjectReference ForceRegion)
{
	local X2StrategyElementTemplateManager Mgr;
	local X2MissionSourceTemplate Source;
	local X2RewardTemplate RewardTemplate;
	local XComGameState_Reward RewardState;
	local array<XComGameState_Reward> Rewards;
	local XComGameState_MissionSite MissionState;
	local XComGameState_WorldRegion Region;
	local array<XComGameState_WorldRegion> Contacted, All;

	Mgr = class'X2StrategyElementTemplateManager'.static.GetStrategyElementTemplateManager();
	Source = X2MissionSourceTemplate(Mgr.FindStrategyElementTemplate('MissionSource_HybridSniper'));
	RewardTemplate = X2RewardTemplate(Mgr.FindStrategyElementTemplate('Reward_HybridSniper'));
	if (Source == none || RewardTemplate == none)
		return false;

	foreach `XCOMHISTORY.IterateByClassType(class'XComGameState_WorldRegion', Region)
	{
		if (Region.ObjectID == AvoidRegion.ObjectID)
			continue;
		All.AddItem(Region);
		if (Region.HaveMadeContact())
			Contacted.AddItem(Region);
	}
	if (Contacted.Length > 0)
		Region = Contacted[`SYNC_RAND_STATIC(Contacted.Length)];
	else if (All.Length > 0)
		Region = All[`SYNC_RAND_STATIC(All.Length)];
	else
		return false;

	if (ForceRegion.ObjectID > 0)
		Region = XComGameState_WorldRegion(`XCOMHISTORY.GetGameStateForObjectID(ForceRegion.ObjectID));

	RewardState = RewardTemplate.CreateInstanceFromTemplate(NewGameState);
	RewardState.GenerateReward(NewGameState, , Region.GetReference());
	Rewards.AddItem(RewardState);

	MissionState = XComGameState_MissionSite(NewGameState.CreateNewStateObject(class'XComGameState_MissionSite_VeilLab'));
	XComGameState_MissionSite_VeilLab(MissionState).LoreVersion = 2;
	MissionState.BuildMission(Source, MissionLocation(Region), Region.GetReference(), Rewards, true, false);
	`log("HybridSniper: oppdrag laget i" @ Region.GetMyTemplate().DisplayName,, 'HybridSniper');
	return true;
}
