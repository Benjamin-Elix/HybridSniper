// The Hybrid Sniper weapon template. Numbers come from XComHybridSniper.ini.
class X2Item_HybridSniper extends X2Item config(HybridSniper);

var config WeaponDamageValue BASEDAMAGE;
var config int AIM;
var config int CRITCHANCE;
var config int CRIT_EXTRA_MAX;   // extra random crit damage, 0..this, on top of BASEDAMAGE Crit
var config int ICLIPSIZE;
var config int ISOUNDRANGE;
var config int IENVIRONMENTDAMAGE;
var config int NUM_UPGRADE_SLOTS;
var config bool STARTING_ITEM;
var config int MOBILITY_PENALTY;

var localized string strQuestName;
var localized string strQuestSummary;

static function array<X2DataTemplate> CreateTemplates()
{
	local array<X2DataTemplate> Weapons;
	`log("HybridSniper: lager vaapenmalen",, 'HybridSniper');
	Weapons.AddItem(CreateHybridSniper());
	Weapons.AddItem(CreateVeilQuestItem());
	return Weapons;
}

static function X2DataTemplate CreateHybridSniper()
{
	local X2WeaponTemplate Template;

	`CREATE_X2TEMPLATE(class'X2WeaponTemplate', Template, 'HybridSniper');
	Template.WeaponPanelImage = "_BeamSniperRifle";
	Template.ItemCat = 'weapon';
	Template.WeaponCat = 'sniper_rifle';
	Template.WeaponTech = 'beam';
	Template.strImage = "img:///HybridSniperContent.UI.HY_Inv_Base";
	Template.EquipSound = "Beam_Weapon_Equip";
	Template.Tier = 5;

	Template.RangeAccuracy = class'X2Item_DefaultWeapons'.default.LONG_BEAM_RANGE;
	Template.BaseDamage = default.BASEDAMAGE;
	Template.Aim = default.AIM;
	Template.CritChance = default.CRITCHANCE;
	Template.iClipSize = default.ICLIPSIZE;
	Template.iSoundRange = default.ISOUNDRANGE;
	Template.iEnvironmentDamage = default.IENVIRONMENTDAMAGE;
	Template.NumUpgradeSlots = default.NUM_UPGRADE_SLOTS;
	Template.iTypicalActionCost = 2;

	Template.InventorySlot = eInvSlot_PrimaryWeapon;
	Template.Abilities.AddItem('HybridSniper_Fire');
	Template.Abilities.AddItem('HybridSniper_Overcharge');
	Template.Abilities.AddItem('HybridSniper_RailLance');
	Template.Abilities.AddItem('SniperRifleOverwatch');
	Template.Abilities.AddItem('OverwatchShot');
	Template.Abilities.AddItem('Reload');
	Template.Abilities.AddItem('HotLoadAmmo');
	Template.Abilities.AddItem('HybridSniper_Recoil');
	Template.Abilities.AddItem('HybridSniper_Heavy');
	if (default.MOBILITY_PENALTY != 0)
		// Egen linje i våpenstatistikken for rifla sin -30 (spillet viser ikke negativ våpen-aim selv).
	// eStat_Invalid så soldat-headeren ikke teller den dobbelt (den har allerede -30 fra Template.Aim).
	if (default.AIM != 0)
		Template.SetUIStatMarkup(class'X2DownloadableContentInfo_HybridSniper'.default.strHY_RifleAimLabel, eStat_Invalid, default.AIM, true);
	Template.SetUIStatMarkup(class'XLocalizedData'.default.MobilityLabel, eStat_Mobility, -default.MOBILITY_PENALTY);

	Template.GameArchetype = "HybridSniperContent.WP_HybridSniper";
	Template.UIArmoryCameraPointTag = 'UIPawnLocation_WeaponUpgrade_Sniper';

	// Default parts (the "A" versions). Upgrades on the same socket replace them.
	Template.AddDefaultAttachment('Optic', "HybridSniperContent.Meshes.SM_HY_Sikte_A", , "img:///HybridSniperContent.UI.HY_Inv_Sikte_A");
	Template.AddDefaultAttachment('Mag', "HybridSniperContent.Meshes.SM_HY_Magasin_A", , "img:///HybridSniperContent.UI.HY_Inv_Magasin_A");
	Template.AddDefaultAttachment('Suppressor', "HybridSniperContent.Meshes.SM_HY_Munning_A_Brems", , "img:///HybridSniperContent.UI.HY_Inv_Munning_A");
	Template.AddDefaultAttachment('Reargrip', "HybridSniperContent.Meshes.SM_HY_Grep_A", , "img:///HybridSniperContent.UI.HY_Inv_Grep_A");
	Template.AddDefaultAttachment('Trigger', "HybridSniperContent.Meshes.SM_HY_Avtrekker_A", , "img:///HybridSniperContent.UI.HY_Inv_Avtrekker_A");
	Template.AddDefaultAttachment('Stock', "HybridSniperContent.Meshes.SM_HY_Kolbe_A", , "img:///HybridSniperContent.UI.HY_Inv_Kolbe_A");
	Template.AddDefaultAttachment('HY_Coil', "HybridSniperContent.Meshes.SM_HY_CoilGlow");
	// Lommelykt fjernet: laseren sitter under løpet

	Template.iPhysicsImpulse = 5;
	Template.StartingItem = default.STARTING_ITEM;
	Template.CanBeBuilt = false;
	Template.bInfiniteItem = false; // Det finnes bare én
	Template.DamageTypeTemplateName = 'Projectile_BeamXCom';

	return Template;
}

// Det som skal hentes i oppdraget (vises i målteksten): Dr. Veils rifle
static function X2DataTemplate CreateVeilQuestItem()
{
	local X2QuestItemTemplate Item;

	`CREATE_X2TEMPLATE(class'X2QuestItemTemplate', Item, 'HybridSniperQuestCase');
	Item.ItemCat = 'quest';
	Item.FriendlyName = default.strQuestName;
	Item.FriendlyNamePlural = default.strQuestName;
	Item.BriefSummary = default.strQuestSummary;
	Item.strImage = "img:///HybridSniperContent.UI.HY_Inv_Full";
	Item.MissionType.AddItem("Recover_Train");
	Item.MissionType.AddItem("Recover_HybridVeil");
	Item.RewardType.AddItem('Reward_HybridSniper');
	Item.MissionSource.AddItem('MissionSource_HybridSniper');
	Item.MissionSource.AddItem('MissionSource_ChosenAmbush');
	return Item;
}
