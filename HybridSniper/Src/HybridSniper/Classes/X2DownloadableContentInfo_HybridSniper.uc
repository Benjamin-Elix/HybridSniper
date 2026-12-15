class X2DownloadableContentInfo_HybridSniper extends X2DownloadableContentInfo;

var config vector HAND_OFFSET;

var localized string strHY_FriendlyName;
var localized string strHY_FriendlyNamePlural;
var localized string strHY_BriefSummary;
var localized string strHY_TacticalText;
var localized string strHY_RecoilFlyover;
var localized string strHY_RecoilName;
var localized string strHY_RecoilHelp;
var localized string strHY_RifleAimLabel;
var localized string strHY_FireName;
var localized string strHY_FireHelp;
var localized string strHY_FireFlyover;
var localized string strHY_OverchargeName;
var localized string strHY_OverchargeHelp;
var localized string strHY_RailName;
var localized string strHY_RailHelp;
var localized string strHY_OverheatName;
var localized string strHY_HeavyName;
var localized string strHY_HeavyDesc;
var localized string strHY_OverheatDesc;

static event OnLoadedSavedGame() { LoadIcons(); }
static event InstallNewCampaign(XComGameState StartState) {}

// Give every weapon upgrade its own Hybrid model, one per grade.
static event OnPostTemplatesCreated()
{
	local X2ItemTemplateManager Mgr;
	local string P;

	LoadIcons();
	Mgr = class'X2ItemTemplateManager'.static.GetItemTemplateManager();
	P = "HybridSniperContent.Meshes.SM_HY_";
	FixHybridNames();
	PatchShotAbilities();

	// Scope (Aim)
	AddPart(Mgr, 'AimUpgrade_Bsc', 'Optic', 'UIPawnLocation_WeaponUpgrade_Sniper_Optic', P $ "Sikte_ScopeBasic", "HY_Inv_Sikte_Basic");
	AddPart(Mgr, 'AimUpgrade_Adv', 'Optic', 'UIPawnLocation_WeaponUpgrade_Sniper_Optic', P $ "Sikte_ScopeAdvanced", "HY_Inv_Sikte_Advanced");
	AddPart(Mgr, 'AimUpgrade_Sup', 'Optic', 'UIPawnLocation_WeaponUpgrade_Sniper_Optic', P $ "Sikte_ScopeSuperior", "HY_Inv_Sikte_Superior");
	// Laser sight (Crit) - its own socket so it shows together with a scope
	AddPart(Mgr, 'CritUpgrade_Bsc', 'HY_Laser', 'UIPawnLocation_WeaponUpgrade_Sniper_Optic', P $ "Laser_Basic", "HY_Inv_Laser_Basic");
	AddPart(Mgr, 'CritUpgrade_Adv', 'HY_Laser', 'UIPawnLocation_WeaponUpgrade_Sniper_Optic', P $ "Laser_Advanced", "HY_Inv_Laser_Advanced");
	AddPart(Mgr, 'CritUpgrade_Sup', 'HY_Laser', 'UIPawnLocation_WeaponUpgrade_Sniper_Optic', P $ "Laser_Superior", "HY_Inv_Laser_Superior");
	// Expanded magazine (ClipSize)
	AddPart(Mgr, 'ClipSizeUpgrade_Bsc', 'Mag', 'UIPawnLocation_WeaponUpgrade_Sniper_Mag', P $ "Magasin_ExpandedBasic", "HY_Inv_Magasin_Basic");
	AddPart(Mgr, 'ClipSizeUpgrade_Adv', 'Mag', 'UIPawnLocation_WeaponUpgrade_Sniper_Mag', P $ "Magasin_ExpandedAdvanced", "HY_Inv_Magasin_Advanced");
	AddPart(Mgr, 'ClipSizeUpgrade_Sup', 'Mag', 'UIPawnLocation_WeaponUpgrade_Sniper_Mag', P $ "Magasin_ExpandedSuperior", "HY_Inv_Magasin_Superior");
	// Hair trigger (FreeFire): grip + trigger
	AddPart(Mgr, 'FreeFireUpgrade_Bsc', 'Reargrip', 'UIPawnLocation_WeaponUpgrade_Sniper_Optic', P $ "Grep_HairTriggerBasic", "HY_Inv_Grep_Basic");
	AddPart(Mgr, 'FreeFireUpgrade_Adv', 'Reargrip', 'UIPawnLocation_WeaponUpgrade_Sniper_Optic', P $ "Grep_HairTriggerAdvanced", "HY_Inv_Grep_Advanced");
	AddPart(Mgr, 'FreeFireUpgrade_Sup', 'Reargrip', 'UIPawnLocation_WeaponUpgrade_Sniper_Optic', P $ "Grep_HairTriggerSuperior", "HY_Inv_Grep_Superior");
	AddPart(Mgr, 'FreeFireUpgrade_Bsc', 'Trigger', '', P $ "Avtrekker_HairTriggerBasic", "HY_Inv_Avtrekker_Basic");
	AddPart(Mgr, 'FreeFireUpgrade_Adv', 'Trigger', '', P $ "Avtrekker_HairTriggerAdvanced", "HY_Inv_Avtrekker_Advanced");
	AddPart(Mgr, 'FreeFireUpgrade_Sup', 'Trigger', '', P $ "Avtrekker_HairTriggerSuperior", "HY_Inv_Avtrekker_Superior");
	// Stock (MissDamage)
	AddPart(Mgr, 'MissDamageUpgrade_Bsc', 'Stock', 'UIPawnLocation_WeaponUpgrade_Sniper_Stock', P $ "Kolbe_StockBasic", "HY_Inv_Kolbe_Basic");
	AddPart(Mgr, 'MissDamageUpgrade_Adv', 'Stock', 'UIPawnLocation_WeaponUpgrade_Sniper_Stock', P $ "Kolbe_StockAdvanced", "HY_Inv_Kolbe_Advanced");
	AddPart(Mgr, 'MissDamageUpgrade_Sup', 'Stock', 'UIPawnLocation_WeaponUpgrade_Sniper_Stock', P $ "Kolbe_StockSuperior", "HY_Inv_Kolbe_Superior");
	// Repeater (FreeKill)
	AddPart(Mgr, 'FreeKillUpgrade_Bsc', 'Suppressor', 'UIPawnLocation_WeaponUpgrade_Sniper_Suppressor', P $ "Munning_RepeaterBasic", "HY_Inv_Munning_Basic");
	AddPart(Mgr, 'FreeKillUpgrade_Adv', 'Suppressor', 'UIPawnLocation_WeaponUpgrade_Sniper_Suppressor', P $ "Munning_RepeaterAdvanced", "HY_Inv_Munning_Advanced");
	AddPart(Mgr, 'FreeKillUpgrade_Sup', 'Suppressor', 'UIPawnLocation_WeaponUpgrade_Sniper_Suppressor', P $ "Munning_RepeaterSuperior", "HY_Inv_Munning_Superior");
}

static function AddPart(X2ItemTemplateManager Mgr, name UpgradeName, name Socket, name CameraTag, string MeshName, string IconName)
{
	local array<X2DataTemplate> Templates;
	local X2DataTemplate DataTemplate;
	local X2WeaponUpgradeTemplate Upgrade;
	local string Icon, InvIcon;

	if (IconName != "")
	{
		Icon = "img:///HybridSniperContent.UI." $ IconName;
		InvIcon = Icon;
	}

	Mgr.FindDataTemplateAllDifficulties(UpgradeName, Templates);
	foreach Templates(DataTemplate)
	{
		Upgrade = X2WeaponUpgradeTemplate(DataTemplate);
		if (Upgrade != none)
		{
			Upgrade.AddUpgradeAttachment(Socket, CameraTag, MeshName, "", 'HybridSniper', , Icon, InvIcon, "img:///UILibrary_StrategyImages.X2InventoryIcons.Inv_weaponIcon_scope");
		}
	}
}

// Community Highlander hook: called when a weapon's visuals are made. Starts the coil heat controller.
static function WeaponInitialized(XGWeapon WeaponArchetype, XComWeapon Weapon, optional XComGameState_Item ItemState=none)
{
	local HybridSniper_HeatController Ctrl;

	LoadIcons();
	if (Weapon == none || ItemState == none || ItemState.GetMyTemplateName() != 'HybridSniper')
		return;

	// Flytter modellen så grepet havner i soldatens hånd
	if (Weapon.Mesh != none)
		Weapon.Mesh.SetTranslation(default.HAND_OFFSET);

	foreach Weapon.ChildActors(class'HybridSniper_HeatController', Ctrl)
		return;

	Ctrl = Weapon.Spawn(class'HybridSniper_HeatController', Weapon);
	if (Ctrl != none)
		Ctrl.Init(Weapon);
}

// Gamle lagringer: legg rifla inn i Avenger-lageret hvis den mangler
static event OnLoadedSavedGameToStrategy()
{
	// Rifla gis ikke lenger gratis. Oppdraget lages hvis forskningen er ferdig og rifla ikke er hentet ennå.
	class'X2StrategyElement_HybridSniper'.static.TrySpawn();
}

// Navnet hentes herfra hvis malens egen tekst ikke ble lastet
static function FixHybridNames()
{
	local X2ItemTemplateManager Mgr;
	local array<X2DataTemplate> Diffs;
	local X2DataTemplate D;
	local X2WeaponTemplate W;

	Mgr = class'X2ItemTemplateManager'.static.GetItemTemplateManager();
	Mgr.FindDataTemplateAllDifficulties('HybridSniper', Diffs);
	foreach Diffs(D)
	{
		W = X2WeaponTemplate(D);
		if (W == none) continue;
		if (W.FriendlyName == "") W.FriendlyName = default.strHY_FriendlyName;
		if (W.FriendlyNamePlural == "") W.FriendlyNamePlural = default.strHY_FriendlyNamePlural;
		if (W.BriefSummary == "") W.BriefSummary = default.strHY_BriefSummary;
		if (W.TacticalText == "") W.TacticalText = default.strHY_TacticalText;
		`log("HybridSniper: navn satt til" @ W.FriendlyName,, 'HybridSniper');
	}

	Diffs.Length = 0;
	class'X2AbilityTemplateManager'.static.GetAbilityTemplateManager().FindDataTemplateAllDifficulties('HybridSniper_Recoil', Diffs);
	foreach Diffs(D)
	{
		if (X2AbilityTemplate(D) == none) continue;
		if (X2AbilityTemplate(D).LocFlyOverText == "") X2AbilityTemplate(D).LocFlyOverText = default.strHY_RecoilFlyover;
		if (X2AbilityTemplate(D).LocFriendlyName == "") X2AbilityTemplate(D).LocFriendlyName = default.strHY_RecoilName;
	}

	SetAbilityText('HybridSniper_Recoil', default.strHY_RecoilName, default.strHY_RecoilHelp);
	SetAbilityText('HybridSniper_Overcharge', default.strHY_OverchargeName, default.strHY_OverchargeHelp);
	SetAbilityText('HybridSniper_RailLance', default.strHY_RailName, default.strHY_RailHelp);
	SetAbilityText('HybridSniper_Heavy', default.strHY_HeavyName, default.strHY_HeavyDesc);

	// Skuddet: navn og hjelpetekst i HUD-en
	Diffs.Length = 0;
	class'X2AbilityTemplateManager'.static.GetAbilityTemplateManager().FindDataTemplateAllDifficulties('HybridSniper_Fire', Diffs);
	foreach Diffs(D)
	{
		if (X2AbilityTemplate(D) == none) continue;
		if (X2AbilityTemplate(D).LocFriendlyName == "") X2AbilityTemplate(D).LocFriendlyName = default.strHY_FireName;
		if (X2AbilityTemplate(D).LocHelpText == "") X2AbilityTemplate(D).LocHelpText = default.strHY_FireHelp;
		if (X2AbilityTemplate(D).LocLongDescription == "") X2AbilityTemplate(D).LocLongDescription = default.strHY_FireHelp;
		if (X2AbilityTemplate(D).LocFlyOverText == "") X2AbilityTemplate(D).LocFlyOverText = default.strHY_FireFlyover;
	}
}

// Deadeye, overwatch-skudd osv.: coilene varmes opp også når disse brukes med Hybrid Sniper
static function PatchShotAbilities()
{
	local X2AbilityTemplateManager AMgr;
	local array<X2DataTemplate> Diffs;
	local X2DataTemplate D;
	local name N;
	local array<name> Names;

	AMgr = class'X2AbilityTemplateManager'.static.GetAbilityTemplateManager();
	Names = class'X2Ability_HybridSniper'.default.FULL_CHARGE_ABILITIES;
	foreach class'X2Ability_HybridSniper'.default.QUICK_CHARGE_ABILITIES(N)
		Names.AddItem(N);
	// Overopphetet rifle kan heller ikke gå i overwatch
	Diffs.Length = 0;
	AMgr.FindDataTemplateAllDifficulties('SniperRifleOverwatch', Diffs);
	foreach Diffs(D)
		if (X2AbilityTemplate(D) != none)
			X2AbilityTemplate(D).AbilityShooterConditions.AddItem(class'X2Ability_HybridSniper'.static.OverheatCondition());

	foreach Names(N)
	{
		Diffs.Length = 0;
		AMgr.FindDataTemplateAllDifficulties(N, Diffs);
		foreach Diffs(D)
			if (X2AbilityTemplate(D) != none)
			{
				X2AbilityTemplate(D).BuildVisualizationFn = class'X2Ability_HybridSniper'.static.HybridShot_BuildVisualization;
				X2AbilityTemplate(D).AbilityShooterConditions.AddItem(class'X2Ability_HybridSniper'.static.OverheatCondition());
			}
		`log("HybridSniper: patched shot visualization for" @ N @ "(" $ Diffs.Length $ ")",, 'HybridSniper');
	}
}

static function SetAbilityText(name AbilityName, string FriendlyName, string HelpText)
{
	local array<X2DataTemplate> Diffs;
	local X2DataTemplate D;
	class'X2AbilityTemplateManager'.static.GetAbilityTemplateManager().FindDataTemplateAllDifficulties(AbilityName, Diffs);
	foreach Diffs(D)
	{
		if (X2AbilityTemplate(D) == none) continue;
		if (X2AbilityTemplate(D).LocFriendlyName == "") X2AbilityTemplate(D).LocFriendlyName = FriendlyName;
		if (X2AbilityTemplate(D).LocHelpText == "") X2AbilityTemplate(D).LocHelpText = HelpText;
		if (X2AbilityTemplate(D).LocLongDescription == "") X2AbilityTemplate(D).LocLongDescription = HelpText;
		if (X2AbilityTemplate(D).LocFlyOverText == "") X2AbilityTemplate(D).LocFlyOverText = FriendlyName;
	}
}

// Det finnes bare én: sjekk alle gjenstander i kampanjen, også de soldatene har på seg
// Ikonene må ligge i minnet før HUD-en kan vise dem
static function LoadIcons(optional out array<Texture2D> Refs)
{
	local array<string> Paths;
	local string P;
	local Object O;

	Refs.Length = 0;
	Paths.AddItem(class'X2Ability_HybridSniper'.default.ICON_CHARGED);
	Paths.AddItem(class'X2Ability_HybridSniper'.default.ICON_OVERCHARGE);
	Paths.AddItem(class'X2Ability_HybridSniper'.default.ICON_RAILLANCE);
	Paths.AddItem(class'X2Ability_HybridSniper'.default.ICON_HEAVY);
	foreach Paths(P)
	{
		if (InStr(P, "img:///") == 0) P = Mid(P, 7);
		O = DynamicLoadObject(P, class'Texture2D');
		`log("HybridSniper: ikon" @ P @ (O != none ? "lastet" : "IKKE FUNNET"),, 'HybridSniper');
		if (Texture2D(O) != none) Refs.AddItem(Texture2D(O));
	}
}

static function bool HybridExists()
{
	local XComGameState_Item Item;
	foreach `XCOMHISTORY.IterateByClassType(class'XComGameState_Item', Item)
	{
		if (Item.GetMyTemplateName() == 'HybridSniper')
			return true;
	}
	return false;
}
